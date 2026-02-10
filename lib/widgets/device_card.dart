import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/device_model.dart';
import '../config/routes.dart';
import 'status_indicator.dart';

class DeviceCard extends StatelessWidget {
  final DeviceModel device;
  final bool selectable;
  final bool selected;
  final VoidCallback? onSelect;

  const DeviceCard({
    super.key,
    required this.device,
    this.selectable = false,
    this.selected = false,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastSeen = DateFormat('MMM d, HH:mm').format(device.lastSeen);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (selectable) {
            onSelect?.call();
          } else {
            Navigator.pushNamed(
              context,
              AppRoutes.deviceDetail,
              arguments: device.deviceId,
            );
          }
        },
        onLongPress: selectable ? null : onSelect,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              if (selectable)
                Checkbox(
                  value: selected,
                  onChanged: (_) => onSelect?.call(),
                ),
              // Device icon with status
              Stack(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Icon(
                      Icons.tablet_android,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: StatusIndicator(isOnline: device.isOnline),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              // Device info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.deviceName.isNotEmpty
                          ? device.deviceName
                          : device.deviceId,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      device.model,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Last seen: $lastSeen',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              // Right side indicators
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // Lock indicator
                  if (device.isLocked)
                    Icon(
                      Icons.lock,
                      size: 18,
                      color: theme.colorScheme.error,
                    ),
                  const SizedBox(height: 4),
                  // Battery indicator
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _batteryIcon(device.batteryLevel),
                        size: 18,
                        color: device.isLowBattery
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${device.batteryLevel}%',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: device.isLowBattery
                              ? theme.colorScheme.error
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _batteryIcon(int level) {
    if (level > 80) return Icons.battery_full;
    if (level > 60) return Icons.battery_5_bar;
    if (level > 40) return Icons.battery_4_bar;
    if (level > 20) return Icons.battery_2_bar;
    return Icons.battery_alert;
  }
}
