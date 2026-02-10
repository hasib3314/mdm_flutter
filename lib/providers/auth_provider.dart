import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../models/device_model.dart';
import '../models/command_model.dart';
import '../services/auth_service.dart';
import '../services/fcm_service.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../services/device_admin_service.dart';
import '../services/kiosk_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FcmService _fcmService = FcmService();
  final FirestoreService _firestoreService = FirestoreService();
  late final LocationService _locationService;
  final DeviceAdminService _deviceAdminService = DeviceAdminService();
  final KioskService _kioskService = KioskService();

  UserModel? _user;
  bool _isLoading = false;
  String? _error;
  bool _isLocked = false;
  String? _lockMessage;
  String? _adminMessage;
  StreamSubscription? _commandSubscription;
  StreamSubscription? _allowedAppsSubscription;
  Timer? _heartbeatTimer;
  Timer? _batteryTimer;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isLocked => _isLocked;
  String? get lockMessage => _lockMessage;
  String? get adminMessage => _adminMessage;

  AuthProvider() {
    _locationService = LocationService(_firestoreService);
  }

  /// Try to restore session from Firebase Auth (auto-login).
  /// Returns true if session was restored, false otherwise.
  Future<bool> tryRestoreSession() async {
    try {
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser == null) return false;

      // Firebase user exists — fetch user model from Firestore
      _user = await _authService.getUserModel(firebaseUser.uid);
      if (_user == null) return false;

      // Session restored — setup background services
      await _setupAfterLogin();
      return true;
    } catch (e) {
      debugPrint('Session restore failed: $e');
      return false;
    }
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _user = await _authService.signIn(email, password);
      if (_user == null) {
        _error = 'User profile not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      await _setupAfterLogin();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = _parseAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> _setupAfterLogin() async {
    // Get and save FCM token
    try {
      await _fcmService.requestPermission();
      final token = await _fcmService.getToken();
      if (token != null && _user != null) {
        await _authService.updateFcmToken(_user!.uid, token);
        _user = _user!.copyWith(fcmToken: token);
      }

      // Listen for token refresh — do NOT call notifyListeners here
      _fcmService.onTokenRefresh.listen((newToken) {
        if (_user != null) {
          _authService.updateFcmToken(_user!.uid, newToken);
        }
      });
    } catch (e) {
      debugPrint('FCM setup error: $e');
    }

    if (!_user!.isAdmin) {
      await _setupUserDevice();
    }
  }

  Future<void> _setupUserDevice() async {
    try {
      // Get device info
      final deviceInfo = await _deviceAdminService.getDeviceInfo();
      final deviceId = deviceInfo['deviceId'] as String;

      // First check if device doc exists, if not create it
      final existingDevice = await _firestoreService.getDevice(deviceId);
      if (existingDevice == null) {
        await _firestoreService.registerDevice(
          DeviceModel(
            deviceId: deviceId,
            userId: _user!.uid,
            deviceName: deviceInfo['deviceName'] ?? '',
            model: deviceInfo['model'] ?? '',
            androidVersion: deviceInfo['androidVersion'] ?? '',
            appVersion: deviceInfo['appVersion'] ?? '',
            isOnline: true,
          ),
        );
      } else {
        await _firestoreService.updateDevice(deviceId, {
          'userId': _user!.uid,
          'deviceName': deviceInfo['deviceName'] ?? '',
          'model': deviceInfo['model'] ?? '',
          'androidVersion': deviceInfo['androidVersion'] ?? '',
          'appVersion': deviceInfo['appVersion'] ?? '',
          'isOnline': true,
          'lastSeen': Timestamp.now(),
        });
      }

      // Update user's deviceId
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .update({'deviceId': deviceId});
      _user = _user!.copyWith(deviceId: deviceId);

      // Location
      final hasPermission = await _locationService.requestPermission();
      if (hasPermission) {
        await _locationService.sendImmediateLocation(deviceId);
        _locationService.startPeriodicLocationUpdates(deviceId);
      }

      // Battery
      final batteryLevel = await _deviceAdminService.getBatteryLevel();
      if (batteryLevel >= 0) {
        await _firestoreService.updateBatteryLevel(deviceId, batteryLevel);
      }

      _startHeartbeat(deviceId);
      _startBatteryMonitoring(deviceId);
      _listenForCommands(deviceId);

      _fcmService.setupMessageHandlers(
        onCommandReceived: (type, payload) => _executeCommand(type, payload),
      );

      // Kiosk mode with allowed apps
      try {
        final allowedApps = await _firestoreService.getAllowedAppPackages();
        await _kioskService.startKioskMode(allowedPackages: allowedApps);
      } catch (_) {}

      // Listen for allowed apps changes
      _allowedAppsSubscription?.cancel();
      _allowedAppsSubscription =
          _firestoreService.getAllowedAppsStream().listen((apps) {
        final packages =
            apps.map((a) => a['packageName'] as String).toList();
        _kioskService.setAllowedApps(packages).catchError((_) {});
      });
    } catch (e) {
      debugPrint('Device setup error: $e');
    }
  }

  void _startHeartbeat(String deviceId) {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _firestoreService.updateHeartbeat(deviceId),
    );
  }

  void _startBatteryMonitoring(String deviceId) {
    _batteryTimer?.cancel();
    _batteryTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) async {
        final level = await _deviceAdminService.getBatteryLevel();
        if (level >= 0) {
          await _firestoreService.updateBatteryLevel(deviceId, level);
        }
      },
    );
  }

  void _listenForCommands(String deviceId) {
    _commandSubscription?.cancel();
    _commandSubscription = _firestoreService
        .getCommandsForDevice(deviceId)
        .listen((commands) async {
      for (final command in commands) {
        if (command.status == CommandStatus.pending) {
          try {
            await _executeCommand(command.type, command.payload);
            await _firestoreService.updateCommandStatus(
                command.id, CommandStatus.executed);
          } catch (e) {
            await _firestoreService.updateCommandStatus(
                command.id, CommandStatus.failed);
          }
        }
      }
    });
  }

  Future<void> _executeCommand(
      CommandType type, Map<String, dynamic> payload) async {
    debugPrint('Executing command: ${type.name} with payload: $payload');
    switch (type) {
      case CommandType.lock:
        _isLocked = true;
        _lockMessage =
            payload['message'] as String? ?? 'Device locked by admin';
        notifyListeners();
        try {
          await _deviceAdminService.lockDevice();
        } catch (_) {}
        if (_user?.deviceId.isNotEmpty == true) {
          await _firestoreService
              .updateDevice(_user!.deviceId, {'isLocked': true});
        }
        break;

      case CommandType.unlock:
        _isLocked = false;
        _lockMessage = null;
        notifyListeners();
        try {
          await _deviceAdminService.unlockDevice();
        } catch (_) {}
        if (_user?.deviceId.isNotEmpty == true) {
          await _firestoreService
              .updateDevice(_user!.deviceId, {'isLocked': false});
        }
        break;

      case CommandType.message:
        _adminMessage = payload['message'] as String? ?? '';
        notifyListeners();
        break;

      case CommandType.locate:
        if (_user?.deviceId.isNotEmpty == true) {
          await _locationService.sendImmediateLocation(_user!.deviceId);
        }
        break;

      case CommandType.ring:
        try {
          await _deviceAdminService.ringDevice();
        } catch (_) {}
        break;

      case CommandType.wipe:
        break;

      case CommandType.enableApp:
        final pkg = payload['packageName'] as String?;
        if (pkg != null) {
          await _deviceAdminService.unhideApp(pkg);
        }
        break;

      case CommandType.disableApp:
        final pkg = payload['packageName'] as String?;
        if (pkg != null) {
          await _deviceAdminService.hideApp(pkg);
        }
        break;
    }
  }

  void dismissMessage() {
    _adminMessage = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (_user != null && !_user!.isAdmin && _user!.deviceId.isNotEmpty) {
      await _firestoreService.updateDeviceStatus(
        _user!.deviceId,
        isOnline: false,
      );
      _locationService.stopPeriodicLocationUpdates();
      try {
        await _kioskService.stopKioskMode();
      } catch (_) {}
    }
    _heartbeatTimer?.cancel();
    _batteryTimer?.cancel();
    _commandSubscription?.cancel();
    _allowedAppsSubscription?.cancel();
    await _authService.signOut();
    _user = null;
    _isLocked = false;
    _lockMessage = null;
    _adminMessage = null;
    notifyListeners();
  }

  String _parseAuthError(dynamic e) {
    if (e is Exception) {
      final msg = e.toString();
      if (msg.contains('user-not-found')) {
        return 'No user found with this email';
      }
      if (msg.contains('wrong-password') ||
          msg.contains('invalid-credential')) {
        return 'Incorrect password';
      }
      if (msg.contains('invalid-email')) return 'Invalid email address';
      if (msg.contains('too-many-requests')) {
        return 'Too many attempts. Try again later';
      }
      if (msg.contains('network-request-failed')) {
        return 'Network error. Check your connection';
      }
    }
    return 'Login failed. Please try again.';
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _batteryTimer?.cancel();
    _commandSubscription?.cancel();
    _allowedAppsSubscription?.cancel();
    _locationService.stopPeriodicLocationUpdates();
    super.dispose();
  }
}
