import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../providers/auth_provider.dart';
import '../../providers/device_provider.dart';
import '../../config/routes.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  @override
  void initState() {
    super.initState();
    context.read<DeviceProvider>().startListening();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authProvider = context.read<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, AppRoutes.login);
              }
            },
          ),
        ],
      ),
      body: Consumer<DeviceProvider>(
        builder: (context, deviceProvider, _) {
          if (deviceProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: () async {
              deviceProvider.startListening();
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Welcome header
                Text(
                  'Welcome, ${authProvider.user?.name ?? 'Admin'}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),

                // Stats cards
                _buildStatsGrid(context, deviceProvider),
                const SizedBox(height: 24),

                // Pie chart
                _buildDeviceStatusChart(context, deviceProvider),
                const SizedBox(height: 24),

                // Quick actions
                _buildQuickActions(context),
                const SizedBox(height: 24),

                // Low battery alerts
                _buildLowBatteryAlerts(context, deviceProvider),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsGrid(BuildContext context, DeviceProvider provider) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _StatCard(
          title: 'Total Devices',
          value: '${provider.totalDevices}',
          icon: Icons.devices,
          color: Theme.of(context).colorScheme.primary,
        ),
        _StatCard(
          title: 'Online',
          value: '${provider.onlineCount}',
          icon: Icons.wifi,
          color: Colors.green,
        ),
        _StatCard(
          title: 'Offline',
          value: '${provider.offlineCount}',
          icon: Icons.wifi_off,
          color: Colors.grey,
        ),
        _StatCard(
          title: 'Low Battery',
          value: '${provider.lowBatteryCount}',
          icon: Icons.battery_alert,
          color: Colors.orange,
        ),
      ],
    );
  }

  Widget _buildDeviceStatusChart(
      BuildContext context, DeviceProvider provider) {
    final online = provider.onlineCount.toDouble();
    final offline = provider.offlineCount.toDouble();
    final locked = provider.lockedCount.toDouble();

    if (provider.totalDevices == 0) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Device Status Overview',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 40,
                  sections: [
                    PieChartSectionData(
                      value: online,
                      title: 'Online\n${online.toInt()}',
                      color: Colors.green,
                      radius: 60,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    PieChartSectionData(
                      value: offline,
                      title: 'Offline\n${offline.toInt()}',
                      color: Colors.grey,
                      radius: 60,
                      titleStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    if (locked > 0)
                      PieChartSectionData(
                        value: locked,
                        title: 'Locked\n${locked.toInt()}',
                        color: Colors.red,
                        radius: 60,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.devices,
                label: 'All Devices',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.deviceList),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionCard(
                icon: Icons.map,
                label: 'Live Map',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.liveLocation),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.person_add,
                label: 'Add User',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.addUser),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionCard(
                icon: Icons.apps,
                label: 'Manage Apps',
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.manageApps),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLowBatteryAlerts(
      BuildContext context, DeviceProvider provider) {
    final lowBatteryDevices =
        provider.allDevices.where((d) => d.isLowBattery).toList();

    if (lowBatteryDevices.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Low Battery Alerts',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.orange,
              ),
        ),
        const SizedBox(height: 8),
        ...lowBatteryDevices.take(5).map(
              (device) => ListTile(
                leading: const Icon(Icons.battery_alert, color: Colors.orange),
                title: Text(device.deviceName.isNotEmpty
                    ? device.deviceName
                    : device.deviceId),
                subtitle: Text('${device.batteryLevel}% remaining'),
                dense: true,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.deviceDetail,
                  arguments: device.deviceId,
                ),
              ),
            ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const Spacer(),
                Text(
                  value,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Icon(icon, size: 32, color: theme.colorScheme.primary),
              const SizedBox(height: 8),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
