// ignore_for_file: deprecated_member_use

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter/material.dart';

import 'commerce_pos_hardware_contracts.dart';

/// Optional hardware status contribution. Device operations stay behind ports.
final class CommercePOSHardwarePlugin implements AlhambraPlugin {
  CommercePOSHardwarePlugin({required this.status});

  static const pluginId = 'andalus.commerce.pos.hardware';
  static const viewId = 'andalus.commerce.pos.hardware.devices.view';
  static const navigationId = 'andalus.commerce.pos.hardware.devices.navigation';

  final POSHardwareStatusPort status;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'POS Hardware',
        version: '0.1.0',
        description: 'Optional POS hardware status and adapter contracts.',
        capabilities: [CapabilityId('commerce.pos.hardware.status.read')],
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(ViewContribution(
      id: viewId,
      ownerId: context.pluginId,
      title: 'POS Hardware',
      icon: null,
      preferredPlacement: ViewPlacement.main,
      builder: (_) => _POSHardwareDevicesView(status: status),
    ));
    context.ui.navigation.register(NavigationContribution(
      id: navigationId,
      ownerId: context.pluginId,
      groupId: BuiltInNavigationGroups.management.id,
      label: 'POS Hardware',
      viewId: viewId,
      order: 30,
    ));
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

class _POSHardwareDevicesView extends StatefulWidget {
  const _POSHardwareDevicesView({required this.status});

  final POSHardwareStatusPort status;

  @override
  State<_POSHardwareDevicesView> createState() => _POSHardwareDevicesViewState();
}

class _POSHardwareDevicesViewState extends State<_POSHardwareDevicesView> {
  late Future<List<POSHardwareDeviceSnapshot>> _devices;

  @override
  void initState() {
    super.initState();
    _devices = widget.status.readDevices();
  }

  @override
  void didUpdateWidget(covariant _POSHardwareDevicesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.status != widget.status) {
      _devices = widget.status.readDevices();
    }
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<POSHardwareDeviceSnapshot>>(
        future: _devices,
        builder: (context, state) {
          if (state.hasError) {
            return Center(child: Text('Unable to load hardware status: ${state.error}'));
          }
          if (!state.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final devices = state.requireData;
          if (devices.isEmpty) {
            return const Center(child: Text('No optional POS hardware configured.'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final device in devices)
                ListTile(
                  leading: Icon(
                    device.available ? Icons.check_circle_outline : Icons.error_outline,
                  ),
                  title: Text(device.displayName),
                  subtitle: Text('${device.deviceType} • ${device.statusLabel}'),
                  trailing: Text(device.available ? 'Available' : 'Unavailable'),
                ),
            ],
          );
        },
      );
}
