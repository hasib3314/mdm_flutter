import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/device_provider.dart';
import '../../config/routes.dart';

class LiveLocationScreen extends StatefulWidget {
  const LiveLocationScreen({super.key});

  @override
  State<LiveLocationScreen> createState() => _LiveLocationScreenState();
}

class _LiveLocationScreenState extends State<LiveLocationScreen> {
  @override
  void initState() {
    super.initState();
    final provider = context.read<DeviceProvider>();
    if (provider.allDevices.isEmpty) {
      provider.startListening();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Locations'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              context.read<DeviceProvider>().startListening();
            },
          ),
        ],
      ),
      body: Consumer<DeviceProvider>(
        builder: (context, deviceProvider, _) {
          if (deviceProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final devicesWithLocation =
              deviceProvider.allDevices.where((d) => d.hasLocation).toList();

          if (devicesWithLocation.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No device locations available'),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: devicesWithLocation.length,
            itemBuilder: (context, index) {
              final device = devicesWithLocation[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: device.isOnline
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.grey.withValues(alpha: 0.15),
                    child: Icon(
                      Icons.location_on,
                      color: device.isOnline ? Colors.green : Colors.grey,
                    ),
                  ),
                  title: Text(
                    device.deviceName.isNotEmpty
                        ? device.deviceName
                        : device.deviceId,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${device.latitude.toStringAsFixed(5)}, ${device.longitude.toStringAsFixed(5)}'
                    '  |  ${device.isOnline ? "Online" : "Offline"}  |  ${device.batteryLevel}%',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.map, color: Colors.blue),
                        tooltip: 'Open in Maps',
                        onPressed: () async {
                          final url = Uri.parse(
                              'https://www.google.com/maps/search/?api=1&query=${device.latitude},${device.longitude}');
                          if (await canLaunchUrl(url)) {
                            await launchUrl(url,
                                mode: LaunchMode.externalApplication);
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline),
                        tooltip: 'Details',
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.deviceDetail,
                            arguments: device.deviceId,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
