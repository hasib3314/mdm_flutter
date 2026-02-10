import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/device_model.dart';
import '../../providers/device_provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/command_button.dart';
import '../../config/routes.dart';

class DeviceDetailScreen extends StatelessWidget {
  final String deviceId;

  const DeviceDetailScreen({super.key, required this.deviceId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Details'),
      ),
      body: Consumer<DeviceProvider>(
        builder: (context, deviceProvider, _) {
          final device = deviceProvider.getDeviceById(deviceId);
          if (device == null) {
            return const Center(child: Text('Device not found'));
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Device header
              _buildDeviceHeader(context, device),
              const SizedBox(height: 16),

              // Command buttons
              _buildCommandSection(context, device),
              const SizedBox(height: 16),

              // Device info
              _buildInfoSection(context, device),
              const SizedBox(height: 16),

              // Location map
              if (device.hasLocation) _buildLocationSection(context, device),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDeviceHeader(BuildContext context, DeviceModel device) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                Icons.tablet_android,
                size: 36,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              device.deviceName.isNotEmpty ? device.deviceName : device.deviceId,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              device.model,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StatusChip(
                  label: device.isOnline ? 'Online' : 'Offline',
                  color: device.isOnline ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 8),
                if (device.isLocked)
                  const _StatusChip(label: 'Locked', color: Colors.red),
                const SizedBox(width: 8),
                _StatusChip(
                  label: '${device.batteryLevel}%',
                  color: device.isLowBattery ? Colors.orange : Colors.green,
                  icon: Icons.battery_std,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommandSection(BuildContext context, DeviceModel device) {
    return Consumer<AdminProvider>(
      builder: (context, admin, _) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Actions',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.1,
                  children: [
                    CommandButton(
                      icon: Icons.lock,
                      label: 'Lock',
                      color: Colors.red,
                      isLoading: admin.isLoading,
                      onPressed: () async {
                        final success =
                            await admin.lockDevice(device.deviceId);
                        if (context.mounted && success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Lock command sent')),
                          );
                        }
                      },
                    ),
                    CommandButton(
                      icon: Icons.lock_open,
                      label: 'Unlock',
                      color: Colors.green,
                      isLoading: admin.isLoading,
                      onPressed: () async {
                        final success =
                            await admin.unlockDevice(device.deviceId);
                        if (context.mounted && success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Unlock command sent')),
                          );
                        }
                      },
                    ),
                    CommandButton(
                      icon: Icons.message,
                      label: 'Message',
                      onPressed: () {
                        Navigator.pushNamed(
                          context,
                          AppRoutes.sendMessage,
                          arguments: device.deviceId,
                        );
                      },
                    ),
                    CommandButton(
                      icon: Icons.location_on,
                      label: 'Locate',
                      color: Colors.blue,
                      isLoading: admin.isLoading,
                      onPressed: () async {
                        final success =
                            await admin.requestLocation(device.deviceId);
                        if (context.mounted && success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Location request sent')),
                          );
                        }
                      },
                    ),
                    CommandButton(
                      icon: Icons.volume_up,
                      label: 'Ring',
                      color: Colors.orange,
                      isLoading: admin.isLoading,
                      onPressed: () async {
                        final success =
                            await admin.ringDevice(device.deviceId);
                        if (context.mounted && success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Ring command sent')),
                          );
                        }
                      },
                    ),
                    CommandButton(
                      icon: Icons.map,
                      label: 'Live Map',
                      color: Colors.teal,
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.liveLocation);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoSection(BuildContext context, DeviceModel device) {
    final theme = Theme.of(context);
    final lastSeen = DateFormat('yyyy-MM-dd HH:mm:ss').format(device.lastSeen);
    final locationUpdated =
        DateFormat('yyyy-MM-dd HH:mm:ss').format(device.locationUpdatedAt);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Device Information',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _InfoRow(label: 'Device ID', value: device.deviceId),
            _InfoRow(label: 'Model', value: device.model),
            _InfoRow(label: 'Android Version', value: device.androidVersion),
            _InfoRow(label: 'App Version', value: device.appVersion),
            _InfoRow(label: 'Battery', value: '${device.batteryLevel}%'),
            _InfoRow(label: 'Last Seen', value: lastSeen),
            if (device.hasLocation)
              _InfoRow(label: 'Location Updated', value: locationUpdated),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSection(BuildContext context, DeviceModel device) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Last Known Location',
              style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 160,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: theme.colorScheme.surfaceContainerHighest,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_on,
                      size: 40, color: theme.colorScheme.primary),
                  const SizedBox(height: 8),
                  Text(
                    '${device.latitude.toStringAsFixed(6)}, ${device.longitude.toStringAsFixed(6)}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () async {
                      final url = Uri.parse(
                          'https://www.google.com/maps/search/?api=1&query=${device.latitude},${device.longitude}');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url,
                            mode: LaunchMode.externalApplication);
                      }
                    },
                    icon: const Icon(Icons.map, size: 18),
                    label: const Text('Open in Google Maps'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const _StatusChip({
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value.isNotEmpty ? value : '-',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
