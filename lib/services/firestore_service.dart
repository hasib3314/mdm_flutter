import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/device_model.dart';
import '../models/command_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ── Devices ──

  Stream<List<DeviceModel>> getDevicesStream() {
    return _firestore.collection('devices').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => DeviceModel.fromFirestore(doc))
              .toList(),
        );
  }

  Future<DeviceModel?> getDevice(String deviceId) async {
    final doc = await _firestore.collection('devices').doc(deviceId).get();
    if (!doc.exists) return null;
    return DeviceModel.fromFirestore(doc);
  }

  Future<void> registerDevice(DeviceModel device) async {
    await _firestore
        .collection('devices')
        .doc(device.deviceId)
        .set(device.toFirestore());
  }

  Future<void> updateDevice(
      String deviceId, Map<String, dynamic> data) async {
    await _firestore.collection('devices').doc(deviceId).update(data);
  }

  Future<void> updateDeviceLocation(
      String deviceId, double lat, double lng) async {
    await _firestore.collection('devices').doc(deviceId).update({
      'location': GeoPoint(lat, lng),
      'locationUpdatedAt': Timestamp.now(),
    });
  }

  Future<void> updateDeviceStatus(String deviceId,
      {required bool isOnline}) async {
    await _firestore.collection('devices').doc(deviceId).update({
      'isOnline': isOnline,
      'lastSeen': Timestamp.now(),
    });
  }

  Future<void> updateHeartbeat(String deviceId) async {
    await _firestore.collection('devices').doc(deviceId).update({
      'lastSeen': Timestamp.now(),
      'isOnline': true,
    });
  }

  Future<void> updateBatteryLevel(String deviceId, int level) async {
    await _firestore.collection('devices').doc(deviceId).update({
      'batteryLevel': level,
    });
  }

  // ── Commands ──

  Future<void> sendCommand(CommandModel command) async {
    await _firestore.collection('commands').add(command.toFirestore());
  }

  Future<void> sendBulkCommand({
    required List<String> deviceIds,
    required CommandType type,
    Map<String, dynamic> payload = const {},
  }) async {
    final batch = _firestore.batch();
    for (final deviceId in deviceIds) {
      final ref = _firestore.collection('commands').doc();
      batch.set(
          ref,
          CommandModel(
            targetDeviceId: deviceId,
            type: type,
            payload: payload,
          ).toFirestore());
    }
    await batch.commit();
  }

  // Simplified query: only filter by targetDeviceId, filter pending in code
  // This avoids needing a composite Firestore index
  Stream<List<CommandModel>> getCommandsForDevice(String deviceId) {
    return _firestore
        .collection('commands')
        .where('targetDeviceId', isEqualTo: deviceId)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CommandModel.fromFirestore(doc))
            .toList());
  }

  Future<void> updateCommandStatus(
      String commandId, CommandStatus status) async {
    await _firestore.collection('commands').doc(commandId).update({
      'status': status.name,
      if (status == CommandStatus.executed) 'executedAt': Timestamp.now(),
    });
  }

  // ── Users ──

  Stream<List<UserModel>> getUsersStream() {
    return _firestore.collection('users').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromFirestore(doc))
              .toList(),
        );
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    return UserModel.fromFirestore(doc);
  }

  // ── Allowed Apps ──

  Future<void> addAllowedApp({
    required String packageName,
    required String appName,
  }) async {
    await _firestore.collection('allowed_apps').doc(packageName).set({
      'packageName': packageName,
      'appName': appName,
      'addedAt': Timestamp.now(),
    });
  }

  Future<void> removeAllowedApp(String packageName) async {
    await _firestore.collection('allowed_apps').doc(packageName).delete();
  }

  Stream<List<Map<String, dynamic>>> getAllowedAppsStream() {
    return _firestore.collection('allowed_apps').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => doc.data())
              .toList(),
        );
  }

  Future<List<String>> getAllowedAppPackages() async {
    final snapshot = await _firestore.collection('allowed_apps').get();
    return snapshot.docs.map((doc) => doc.id).toList();
  }
}
