import 'package:cloud_firestore/cloud_firestore.dart';

class DeviceModel {
  final String deviceId;
  final String userId;
  final String deviceName;
  final String model;
  final String androidVersion;
  final int batteryLevel;
  final bool isOnline;
  final bool isLocked;
  final DateTime lastSeen;
  final double latitude;
  final double longitude;
  final DateTime locationUpdatedAt;
  final String appVersion;

  DeviceModel({
    required this.deviceId,
    this.userId = '',
    this.deviceName = '',
    this.model = '',
    this.androidVersion = '',
    this.batteryLevel = 100,
    this.isOnline = false,
    this.isLocked = false,
    DateTime? lastSeen,
    this.latitude = 0.0,
    this.longitude = 0.0,
    DateTime? locationUpdatedAt,
    this.appVersion = '',
  })  : lastSeen = lastSeen ?? DateTime.now(),
        locationUpdatedAt = locationUpdatedAt ?? DateTime.now();

  bool get hasLocation => latitude != 0.0 || longitude != 0.0;
  bool get isLowBattery => batteryLevel < 20;

  factory DeviceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final GeoPoint? geoPoint = data['location'] as GeoPoint?;
    return DeviceModel(
      deviceId: doc.id,
      userId: data['userId'] ?? '',
      deviceName: data['deviceName'] ?? '',
      model: data['model'] ?? '',
      androidVersion: data['androidVersion'] ?? '',
      batteryLevel: data['batteryLevel'] ?? 100,
      isOnline: data['isOnline'] ?? false,
      isLocked: data['isLocked'] ?? false,
      lastSeen: (data['lastSeen'] as Timestamp?)?.toDate() ?? DateTime.now(),
      latitude: geoPoint?.latitude ?? 0.0,
      longitude: geoPoint?.longitude ?? 0.0,
      locationUpdatedAt:
          (data['locationUpdatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      appVersion: data['appVersion'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'deviceName': deviceName,
      'model': model,
      'androidVersion': androidVersion,
      'batteryLevel': batteryLevel,
      'isOnline': isOnline,
      'isLocked': isLocked,
      'lastSeen': Timestamp.fromDate(lastSeen),
      'location': GeoPoint(latitude, longitude),
      'locationUpdatedAt': Timestamp.fromDate(locationUpdatedAt),
      'appVersion': appVersion,
    };
  }

  DeviceModel copyWith({
    String? deviceId,
    String? userId,
    String? deviceName,
    String? model,
    String? androidVersion,
    int? batteryLevel,
    bool? isOnline,
    bool? isLocked,
    DateTime? lastSeen,
    double? latitude,
    double? longitude,
    DateTime? locationUpdatedAt,
    String? appVersion,
  }) {
    return DeviceModel(
      deviceId: deviceId ?? this.deviceId,
      userId: userId ?? this.userId,
      deviceName: deviceName ?? this.deviceName,
      model: model ?? this.model,
      androidVersion: androidVersion ?? this.androidVersion,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      isOnline: isOnline ?? this.isOnline,
      isLocked: isLocked ?? this.isLocked,
      lastSeen: lastSeen ?? this.lastSeen,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      locationUpdatedAt: locationUpdatedAt ?? this.locationUpdatedAt,
      appVersion: appVersion ?? this.appVersion,
    );
  }
}
