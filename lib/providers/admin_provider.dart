import 'package:flutter/material.dart';
import '../models/command_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class AdminProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _error;
  final Set<String> _selectedDeviceIds = {};

  bool get isLoading => _isLoading;
  String? get error => _error;
  Set<String> get selectedDeviceIds => _selectedDeviceIds;
  bool get hasSelection => _selectedDeviceIds.isNotEmpty;

  // ── Device Commands ──

  Future<bool> lockDevice(String deviceId, {String? message}) async {
    return _sendCommand(
      deviceId: deviceId,
      type: CommandType.lock,
      payload: message != null ? {'message': message} : {},
    );
  }

  Future<bool> unlockDevice(String deviceId) async {
    return _sendCommand(
      deviceId: deviceId,
      type: CommandType.unlock,
    );
  }

  Future<bool> sendMessage(String deviceId, String message) async {
    return _sendCommand(
      deviceId: deviceId,
      type: CommandType.message,
      payload: {'message': message},
    );
  }

  Future<bool> requestLocation(String deviceId) async {
    return _sendCommand(
      deviceId: deviceId,
      type: CommandType.locate,
    );
  }

  Future<bool> ringDevice(String deviceId) async {
    return _sendCommand(
      deviceId: deviceId,
      type: CommandType.ring,
    );
  }

  Future<bool> _sendCommand({
    required String deviceId,
    required CommandType type,
    Map<String, dynamic> payload = const {},
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _firestoreService.sendCommand(CommandModel(
        targetDeviceId: deviceId,
        type: type,
        payload: payload,
      ));
      return true;
    } catch (e) {
      _error = 'Failed to send command: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Bulk Actions ──

  void toggleDeviceSelection(String deviceId) {
    if (_selectedDeviceIds.contains(deviceId)) {
      _selectedDeviceIds.remove(deviceId);
    } else {
      _selectedDeviceIds.add(deviceId);
    }
    notifyListeners();
  }

  void selectAll(List<String> deviceIds) {
    _selectedDeviceIds.addAll(deviceIds);
    notifyListeners();
  }

  void clearSelection() {
    _selectedDeviceIds.clear();
    notifyListeners();
  }

  Future<bool> bulkLock({String? message}) async {
    return _bulkCommand(CommandType.lock,
        payload: message != null ? {'message': message} : {});
  }

  Future<bool> bulkUnlock() async {
    return _bulkCommand(CommandType.unlock);
  }

  Future<bool> bulkMessage(String message) async {
    return _bulkCommand(CommandType.message, payload: {'message': message});
  }

  Future<bool> _bulkCommand(CommandType type,
      {Map<String, dynamic> payload = const {}}) async {
    if (_selectedDeviceIds.isEmpty) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _firestoreService.sendBulkCommand(
        deviceIds: _selectedDeviceIds.toList(),
        type: type,
        payload: payload,
      );
      _selectedDeviceIds.clear();
      return true;
    } catch (e) {
      _error = 'Failed to send bulk command: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── User Management ──

  Future<bool> registerNewUser({
    required String email,
    required String password,
    required String name,
    required String adminEmail,
    required String adminPassword,
    String deviceId = '',
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      await _authService.registerUserAsAdmin(
        email: email,
        password: password,
        name: name,
        role: 'user',
        adminEmail: adminEmail,
        adminPassword: adminPassword,
        deviceId: deviceId,
      );
      return true;
    } catch (e) {
      _error = 'Failed to register user: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
