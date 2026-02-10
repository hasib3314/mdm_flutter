import 'dart:async';
import 'package:geolocator/geolocator.dart';
import 'firestore_service.dart';

class LocationService {
  final FirestoreService _firestoreService;
  Timer? _locationTimer;

  LocationService(this._firestoreService);

  Future<bool> requestPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return false;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }

    if (permission == LocationPermission.deniedForever) return false;

    return true;
  }

  Future<Position?> getCurrentPosition() async {
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      return null;
    }
  }

  void startPeriodicLocationUpdates(String deviceId,
      {Duration interval = const Duration(minutes: 5)}) {
    _locationTimer?.cancel();
    // Send immediately, then periodically
    _sendLocation(deviceId);
    _locationTimer = Timer.periodic(interval, (_) => _sendLocation(deviceId));
  }

  void stopPeriodicLocationUpdates() {
    _locationTimer?.cancel();
    _locationTimer = null;
  }

  Future<void> _sendLocation(String deviceId) async {
    final position = await getCurrentPosition();
    if (position != null) {
      await _firestoreService.updateDeviceLocation(
        deviceId,
        position.latitude,
        position.longitude,
      );
    }
  }

  Future<void> sendImmediateLocation(String deviceId) async {
    await _sendLocation(deviceId);
  }
}
