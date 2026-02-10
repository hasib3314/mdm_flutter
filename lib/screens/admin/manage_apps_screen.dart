import 'dart:convert';
import 'package:flutter/material.dart';
import '../../services/device_admin_service.dart';
import '../../services/firestore_service.dart';

class ManageAppsScreen extends StatefulWidget {
  const ManageAppsScreen({super.key});

  @override
  State<ManageAppsScreen> createState() => _ManageAppsScreenState();
}

class _ManageAppsScreenState extends State<ManageAppsScreen> {
  final DeviceAdminService _deviceAdmin = DeviceAdminService();
  final FirestoreService _firestoreService = FirestoreService();

  List<Map<String, dynamic>> _installedApps = [];
  List<String> _allowedPackages = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    final apps = await _deviceAdmin.getInstalledApps();
    final allowed = await _firestoreService.getAllowedAppPackages();

    setState(() {
      _installedApps = apps;
      _allowedPackages = allowed;
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> get _filteredApps {
    if (_searchQuery.isEmpty) return _installedApps;
    final query = _searchQuery.toLowerCase();
    return _installedApps
        .where((app) =>
            (app['appName'] as String).toLowerCase().contains(query) ||
            (app['packageName'] as String).toLowerCase().contains(query))
        .toList();
  }

  Future<void> _toggleApp(String packageName, String appName, bool allow) async {
    if (allow) {
      await _firestoreService.addAllowedApp(
        packageName: packageName,
        appName: appName,
      );
      setState(() => _allowedPackages.add(packageName));
    } else {
      await _firestoreService.removeAllowedApp(packageName);
      setState(() => _allowedPackages.remove(packageName));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Allowed Apps'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Column(
        children: [
          // Info banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
            child: Text(
              'Select apps that users can open on their tablets. '
              '${_allowedPackages.length} apps allowed.',
              style: theme.textTheme.bodySmall,
            ),
          ),

          // Search
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search apps...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value);
              },
            ),
          ),

          // App list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredApps.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.apps, size: 64, color: theme.disabledColor),
                            const SizedBox(height: 16),
                            Text(
                              'No apps found',
                              style: TextStyle(color: theme.disabledColor),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Run this on a tablet to see installed apps',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _filteredApps.length,
                        itemBuilder: (context, index) {
                          final app = _filteredApps[index];
                          final packageName = app['packageName'] as String;
                          final appName = app['appName'] as String;
                          final iconBase64 = app['icon'] as String?;
                          final isAllowed = _allowedPackages.contains(packageName);

                          return ListTile(
                            leading: iconBase64 != null && iconBase64.isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.memory(
                                      base64Decode(iconBase64),
                                      width: 40,
                                      height: 40,
                                      errorBuilder: (_, e, st) =>
                                          const Icon(Icons.android, size: 40),
                                    ),
                                  )
                                : const Icon(Icons.android, size: 40),
                            title: Text(appName),
                            subtitle: Text(
                              packageName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: Switch(
                              value: isAllowed,
                              onChanged: (value) =>
                                  _toggleApp(packageName, appName, value),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
