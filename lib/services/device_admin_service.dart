import 'package:flutter/services.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

class DeviceAdminService {
  static const _channel = MethodChannel('com.example.mdm_flutter/mdm');

  Future<void> lockDevice() async {
    await _channel.invokeMethod('lockDevice');
  }

  Future<void> unlockDevice() async {
    await _channel.invokeMethod('unlockDevice');
  }

  Future<void> ringDevice() async {
    await _channel.invokeMethod('ringDevice');
  }

  Future<void> stopRinging() async {
    await _channel.invokeMethod('stopRinging');
  }

  Future<bool> isDeviceOwner() async {
    final result = await _channel.invokeMethod<bool>('isDeviceOwner');
    return result ?? false;
  }

  Future<Map<String, dynamic>> getDeviceInfo() async {
    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;
    final packageInfo = await PackageInfo.fromPlatform();

    return {
      'deviceName': androidInfo.device,
      'model':
          '${androidInfo.manufacturer} ${androidInfo.model}',
      'androidVersion':
          'Android ${androidInfo.version.release} (SDK ${androidInfo.version.sdkInt})',
      'appVersion': '${packageInfo.version}+${packageInfo.buildNumber}',
      'deviceId': androidInfo.id,
    };
  }

  Future<String> getAndroidId() async {
    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;
    return androidInfo.id;
  }

  Future<int> getBatteryLevel() async {
    try {
      final level = await _channel.invokeMethod<int>('getBatteryLevel');
      return level ?? -1;
    } catch (_) {
      return -1;
    }
  }

  // ── App Management ──

  Future<List<Map<String, dynamic>>> getInstalledApps() async {
    try {
      final result = await _channel.invokeMethod('getInstalledApps');
      if (result is List) {
        return result.map((item) {
          final map = Map<String, dynamic>.from(item as Map);
          return map;
        }).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<void> launchApp(String packageName) async {
    await _channel.invokeMethod('launchApp', {'packageName': packageName});
  }

  Future<void> hideApp(String packageName) async {
    await _channel.invokeMethod('hideApp', {'packageName': packageName});
  }

  Future<void> unhideApp(String packageName) async {
    await _channel.invokeMethod('unhideApp', {'packageName': packageName});
  }
}
