// ignore_for_file: deprecated_member_use

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter/material.dart';

import 'commerce_pos_contracts.dart';

/// POS terminal entry point; transaction workflows are composed by the host.
final class CommercePOSPlugin implements AlhambraPlugin {
  CommercePOSPlugin({required this.terminal});

  static const pluginId = 'andalus.commerce.pos';
  static const terminalViewId = 'andalus.commerce.pos.terminal.view';
  static const terminalNavigationId = 'andalus.commerce.pos.terminal.navigation';

  final POSTerminalPort terminal;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Commerce POS',
        version: '0.1.0',
        description: 'Host-composed point-of-sale terminal experience.',
        capabilities: [
          CapabilityId('commerce.pos.terminal.read'),
          CapabilityId('commerce.pos.sale.start'),
        ],
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(ViewContribution(
      id: terminalViewId,
      ownerId: context.pluginId,
      title: 'POS Terminal',
      icon: null,
      preferredPlacement: ViewPlacement.main,
      builder: (_) => _POSTerminalView(terminal: terminal),
    ));
    context.ui.navigation.register(NavigationContribution(
      id: terminalNavigationId,
      ownerId: context.pluginId,
      groupId: BuiltInNavigationGroups.management.id,
      label: 'POS Terminal',
      viewId: terminalViewId,
      order: 20,
    ));
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

class _POSTerminalView extends StatefulWidget {
  const _POSTerminalView({required this.terminal});

  final POSTerminalPort terminal;

  @override
  State<_POSTerminalView> createState() => _POSTerminalViewState();
}

class _POSTerminalViewState extends State<_POSTerminalView> {
  late Future<POSTerminalSnapshot> _snapshot;
  bool _starting = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _snapshot = widget.terminal.readCurrent();
  }

  @override
  void didUpdateWidget(covariant _POSTerminalView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.terminal != widget.terminal) {
      _snapshot = widget.terminal.readCurrent();
    }
  }

  Future<void> _startSale(String terminalId) async {
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      await widget.terminal.startSale(terminalId: terminalId);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<POSTerminalSnapshot>(
        future: _snapshot,
        builder: (context, state) {
          if (state.hasError) {
            return Center(child: Text('Unable to load POS terminal: ${state.error}'));
          }
          if (!state.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final terminal = state.requireData;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(terminal.displayName, style: Theme.of(context).textTheme.headlineSmall),
              ListTile(title: const Text('Terminal'), subtitle: Text(terminal.terminalId)),
              ListTile(title: const Text('Register'), subtitle: Text(terminal.registerLabel)),
              ListTile(title: const Text('Status'), subtitle: Text(terminal.statusLabel)),
              if (_error != null) Text('Unable to start sale: $_error'),
              FilledButton.icon(
                onPressed: _starting || !terminal.canStartSale
                    ? null
                    : () => _startSale(terminal.terminalId),
                icon: _starting
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.point_of_sale),
                label: Text(_starting ? 'Opening sale…' : 'Start sale'),
              ),
            ],
          );
        },
      );
}
