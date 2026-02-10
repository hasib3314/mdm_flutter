import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/device_admin_service.dart';
import '../../services/firestore_service.dart';

class AppLauncherScreen extends StatefulWidget {
  const AppLauncherScreen({super.key});

  @override
  State<AppLauncherScreen> createState() => _AppLauncherScreenState();
}

class _AppLauncherScreenState extends State<AppLauncherScreen> {
  final DeviceAdminService _deviceAdmin = DeviceAdminService();
  final FirestoreService _firestoreService = FirestoreService();

  List<Map<String, dynamic>> _allowedApps = [];
  List<Map<String, dynamic>> _installedApps = [];
  bool _isLoading = true;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _loadInstalledApps();
    _listenForAllowedApps();
  }

  Future<void> _loadInstalledApps() async {
    final apps = await _deviceAdmin.getInstalledApps();
    setState(() {
      _installedApps = apps;
    });
  }

  void _listenForAllowedApps() {
    _subscription = _firestoreService.getAllowedAppsStream().listen((apps) {
      final allowedPackages =
          apps.map((a) => a['packageName'] as String).toSet();

      // Filter installed apps to only show allowed ones
      final filtered = _installedApps
          .where((app) => allowedPackages.contains(app['packageName']))
          .toList();

      // Also add allowed apps that may not be in installed list
      // (with info from Firestore)
      for (final app in apps) {
        final pkg = app['packageName'] as String;
        if (!filtered.any((f) => f['packageName'] == pkg)) {
          filtered.add({
            'packageName': pkg,
            'appName': app['appName'] ?? pkg,
            'icon': '',
          });
        }
      }

      setState(() {
        _allowedApps = filtered;
        _isLoading = false;
      });
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Apps'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _allowedApps.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.apps, size: 64, color: theme.disabledColor),
                      const SizedBox(height: 16),
                      Text(
                        'No apps available',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.disabledColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your admin has not enabled any apps yet.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.75,
                  ),
                  itemCount: _allowedApps.length,
                  itemBuilder: (context, index) {
                    final app = _allowedApps[index];
                    final appName = app['appName'] as String;
                    final packageName = app['packageName'] as String;
                    final iconBase64 = app['icon'] as String? ?? '';

                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _deviceAdmin.launchApp(packageName),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              color: theme.colorScheme.surfaceContainerHighest,
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: iconBase64.isNotEmpty
                                ? Image.memory(
                                    base64Decode(iconBase64),
                                    width: 56,
                                    height: 56,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, e, st) => Icon(
                                      Icons.android,
                                      size: 32,
                                      color: theme.colorScheme.primary,
                                    ),
                                  )
                                : Icon(
                                    Icons.android,
                                    size: 32,
                                    color: theme.colorScheme.primary,
                                  ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            appName,
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
