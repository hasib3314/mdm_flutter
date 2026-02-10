import 'package:flutter/material.dart';
import '../screens/auth/login_screen.dart';
import '../screens/admin/admin_dashboard.dart';
import '../screens/admin/device_list_screen.dart';
import '../screens/admin/device_detail_screen.dart';
import '../screens/admin/live_location_screen.dart';
import '../screens/admin/send_message_screen.dart';
import '../screens/admin/add_user_screen.dart';
import '../screens/admin/manage_apps_screen.dart';
import '../screens/user/user_home_screen.dart';
import '../screens/user/user_profile_screen.dart';
import '../screens/user/app_launcher_screen.dart';

class AppRoutes {
  static const String login = '/login';
  static const String adminDashboard = '/admin';
  static const String deviceList = '/admin/devices';
  static const String deviceDetail = '/admin/device';
  static const String liveLocation = '/admin/live-location';
  static const String sendMessage = '/admin/send-message';
  static const String addUser = '/admin/add-user';
  static const String manageApps = '/admin/manage-apps';
  static const String userHome = '/user';
  static const String userProfile = '/user/profile';
  static const String appLauncher = '/user/apps';

  static Map<String, WidgetBuilder> get routes => {
        login: (_) => const LoginScreen(),
        adminDashboard: (_) => const AdminDashboard(),
        deviceList: (_) => const DeviceListScreen(),
        liveLocation: (_) => const LiveLocationScreen(),
        addUser: (_) => const AddUserScreen(),
        manageApps: (_) => const ManageAppsScreen(),
        userHome: (_) => const UserHomeScreen(),
        userProfile: (_) => const UserProfileScreen(),
        appLauncher: (_) => const AppLauncherScreen(),
      };

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case deviceDetail:
        final deviceId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => DeviceDetailScreen(deviceId: deviceId),
        );
      case sendMessage:
        final deviceId = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => SendMessageScreen(deviceId: deviceId),
        );
      default:
        return null;
    }
  }
}
