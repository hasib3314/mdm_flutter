import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../models/command_model.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase for background isolate
  await Firebase.initializeApp();

  debugPrint('Background message: ${message.data}');

  final data = message.data;
  if (!data.containsKey('command')) return;

  final command = data['command'] as String;

  // Update command status in Firestore from background
  try {
    final firestore = FirebaseFirestore.instance;

    // For commands that need Firestore updates (lock/unlock status)
    if (data.containsKey('deviceId')) {
      final deviceId = data['deviceId'] as String;
      switch (command) {
        case 'lock':
          await firestore.collection('devices').doc(deviceId).update({
            'isLocked': true,
          });
          break;
        case 'unlock':
          await firestore.collection('devices').doc(deviceId).update({
            'isLocked': false,
          });
          break;
      }
    }
  } catch (e) {
    debugPrint('Background handler error: $e');
  }
}

class FcmService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<String?> getToken() async {
    return await _messaging.getToken();
  }

  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  Future<void> requestPermission() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      criticalAlert: true,
    );
  }

  void setupMessageHandlers({
    required Function(CommandType type, Map<String, dynamic> payload)
        onCommandReceived,
  }) {
    // Foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _handleMessage(message, onCommandReceived);
    });

    // When app is opened from background via notification
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleMessage(message, onCommandReceived);
    });
  }

  void _handleMessage(
    RemoteMessage message,
    Function(CommandType type, Map<String, dynamic> payload) onCommandReceived,
  ) {
    final data = message.data;
    if (data.containsKey('command')) {
      final commandStr = data['command'] as String;
      final type = CommandType.values.firstWhere(
        (e) => e.name == commandStr,
        orElse: () => CommandType.message,
      );

      Map<String, dynamic> payload = {};
      if (data.containsKey('payload')) {
        try {
          payload = jsonDecode(data['payload'] as String);
        } catch (_) {
          payload = {'raw': data['payload']};
        }
      }

      onCommandReceived(type, payload);
    }
  }

  Future<void> subscribeToTopic(String topic) async {
    await _messaging.subscribeToTopic(topic);
  }

  Future<void> unsubscribeFromTopic(String topic) async {
    await _messaging.unsubscribeFromTopic(topic);
  }
}
