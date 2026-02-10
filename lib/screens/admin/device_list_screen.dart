import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/device_provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/device_card.dart';

class DeviceListScreen extends StatefulWidget {
  const DeviceListScreen({super.key});

  @override
  State<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends State<DeviceListScreen> {
  final _searchController = TextEditingController();
  bool _isSelectionMode = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<DeviceProvider>();
    if (provider.allDevices.isEmpty) {
      provider.startListening();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: _isSelectionMode
            ? Consumer<AdminProvider>(
                builder: (context, admin, child) =>
                    Text('${admin.selectedDeviceIds.length} selected'),
              )
            : const Text('Devices'),
        actions: [
          if (_isSelectionMode) ...[
            IconButton(
              icon: const Icon(Icons.select_all),
              tooltip: 'Select All',
              onPressed: () {
                final deviceProvider = context.read<DeviceProvider>();
                final adminProvider = context.read<AdminProvider>();
                adminProvider.selectAll(
                  deviceProvider.devices.map((d) => d.deviceId).toList(),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                setState(() => _isSelectionMode = false);
                context.read<AdminProvider>().clearSelection();
              },
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search devices...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          context.read<DeviceProvider>().setSearchQuery('');
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                context.read<DeviceProvider>().setSearchQuery(value);
              },
            ),
          ),

          // Filter chips
          Consumer<DeviceProvider>(
            builder: (context, provider, _) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All (${provider.totalDevices})',
                      selected: provider.filter == 'all',
                      onSelected: () => provider.setFilter('all'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Online (${provider.onlineCount})',
                      selected: provider.filter == 'online',
                      onSelected: () => provider.setFilter('online'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Offline (${provider.offlineCount})',
                      selected: provider.filter == 'offline',
                      onSelected: () => provider.setFilter('offline'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Locked (${provider.lockedCount})',
                      selected: provider.filter == 'locked',
                      onSelected: () => provider.setFilter('locked'),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Low Battery (${provider.lowBatteryCount})',
                      selected: provider.filter == 'lowBattery',
                      onSelected: () => provider.setFilter('lowBattery'),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),

          // Device list
          Expanded(
            child: Consumer2<DeviceProvider, AdminProvider>(
              builder: (context, deviceProvider, adminProvider, _) {
                if (deviceProvider.isLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                final devices = deviceProvider.devices;

                if (devices.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.devices, size: 64, color: theme.disabledColor),
                        const SizedBox(height: 16),
                        Text(
                          'No devices found',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.disabledColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: devices.length,
                  itemBuilder: (context, index) {
                    final device = devices[index];
                    return DeviceCard(
                      device: device,
                      selectable: _isSelectionMode,
                      selected: adminProvider.selectedDeviceIds
                          .contains(device.deviceId),
                      onSelect: () {
                        if (!_isSelectionMode) {
                          setState(() => _isSelectionMode = true);
                        }
                        adminProvider.toggleDeviceSelection(device.deviceId);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      // Bulk action bar
      bottomNavigationBar: _isSelectionMode
          ? Consumer<AdminProvider>(
              builder: (context, admin, _) {
                if (!admin.hasSelection) return const SizedBox.shrink();
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 8,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _BulkActionButton(
                        icon: Icons.lock,
                        label: 'Lock All',
                        onTap: () async {
                          await admin.bulkLock();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Lock command sent')),
                            );
                          }
                        },
                      ),
                      _BulkActionButton(
                        icon: Icons.lock_open,
                        label: 'Unlock All',
                        onTap: () async {
                          await admin.bulkUnlock();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Unlock command sent')),
                            );
                          }
                        },
                      ),
                      _BulkActionButton(
                        icon: Icons.message,
                        label: 'Message',
                        onTap: () => _showBulkMessageDialog(context, admin),
                      ),
                    ],
                  ),
                );
              },
            )
          : null,
    );
  }

  void _showBulkMessageDialog(BuildContext context, AdminProvider admin) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send Message to Selected Devices'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Enter message...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.isNotEmpty) {
                await admin.bulkMessage(controller.text);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Message sent')),
                  );
                }
              }
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
    );
  }
}

class _BulkActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _BulkActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
