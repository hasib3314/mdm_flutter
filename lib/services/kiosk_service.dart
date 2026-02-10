import 'package:flutter/services.dart';

class KioskService {
  static const _channel = MethodChannel('com.example.mdm_flutter/mdm');

  Future<void> startKioskMode({List<String> allowedPackages = const []}) async {
    try {
      await _channel.invokeMethod('startKioskMode', {
        'allowedPackages': allowedPackages,
      });
    } on PlatformException catch (e) {
      throw Exception('Failed to start kiosk mode: ${e.message}');
    }
  }

  Future<void> stopKioskMode() async {
    try {
      await _channel.invokeMethod('stopKioskMode');
    } on PlatformException catch (e) {
      throw Exception('Failed to stop kiosk mode: ${e.message}');
    }
  }

  Future<bool> isInKioskMode() async {
    try {
      final result = await _channel.invokeMethod<bool>('isInKioskMode');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> disableStatusBar() async {
    await _channel.invokeMethod('disableStatusBar');
  }

  Future<void> enableStatusBar() async {
    await _channel.invokeMethod('enableStatusBar');
  }

  Future<void> setAllowedApps(List<String> packages) async {
    await _channel.invokeMethod('setAllowedApps', {'packages': packages});
  }
}
