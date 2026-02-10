import 'dart:async';
import 'package:flutter/material.dart';
import '../models/device_model.dart';
import '../services/firestore_service.dart';

class DeviceProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<DeviceModel> _devices = [];
  bool _isLoading = false;
  String _searchQuery = '';
  String _filter = 'all'; // all, online, offline, locked, lowBattery
  StreamSubscription? _subscription;

  List<DeviceModel> get devices => _filteredDevices;
  List<DeviceModel> get allDevices => _devices;
  bool get isLoading => _isLoading;
  String get filter => _filter;
  String get searchQuery => _searchQuery;

  int get totalDevices => _devices.length;
  int get onlineCount => _devices.where((d) => d.isOnline).length;
  int get offlineCount => _devices.where((d) => !d.isOnline).length;
  int get lockedCount => _devices.where((d) => d.isLocked).length;
  int get lowBatteryCount => _devices.where((d) => d.isLowBattery).length;

  List<DeviceModel> get _filteredDevices {
    var filtered = _devices;

    // Apply filter
    switch (_filter) {
      case 'online':
        filtered = filtered.where((d) => d.isOnline).toList();
        break;
      case 'offline':
        filtered = filtered.where((d) => !d.isOnline).toList();
        break;
      case 'locked':
        filtered = filtered.where((d) => d.isLocked).toList();
        break;
      case 'lowBattery':
        filtered = filtered.where((d) => d.isLowBattery).toList();
        break;
    }

    // Apply search
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered
          .where((d) =>
              d.deviceName.toLowerCase().contains(query) ||
              d.model.toLowerCase().contains(query) ||
              d.deviceId.toLowerCase().contains(query))
          .toList();
    }

    return filtered;
  }

  void startListening() {
    _isLoading = true;
    notifyListeners();

    _subscription?.cancel();
    _subscription = _firestoreService.getDevicesStream().listen(
      (devices) {
        _devices = devices;
        _isLoading = false;
        notifyListeners();
      },
      onError: (e) {
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  void setFilter(String filter) {
    _filter = filter;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  DeviceModel? getDeviceById(String deviceId) {
    try {
      return _devices.firstWhere((d) => d.deviceId == deviceId);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
