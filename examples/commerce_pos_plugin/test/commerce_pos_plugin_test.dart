import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime_core.dart';
import 'package:commerce_pos_plugin/commerce_pos_plugin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Commerce POS plugin', () {
    test('terminal projection requires stable non-empty identifiers', () {
      expect(
        () => POSTerminalSnapshot(
          terminalId: ' ',
          displayName: 'Front counter',
          registerLabel: 'Register 1',
          statusLabel: 'Ready',
          canStartSale: true,
        ),
        throwsArgumentError,
      );
    });

    test('declares POS-only capabilities and stable plugin identity', () {
      final plugin = CommercePOSPlugin(terminal: _Terminal());
      expect(plugin.metadata.id, CommercePOSPlugin.pluginId);
      expect(
        plugin.metadata.capabilities.map((item) => item.value),
        containsAll([
          'commerce.pos.terminal.read',
          'commerce.pos.sale.start',
        ]),
      );
    });

    test('runtime activation and deactivation clean up contributions', () async {
      final runtime = ExtensionRuntime();
      final manager = PluginManager(runtime: runtime);
      final plugin = CommercePOSPlugin(terminal: _Terminal());

      await manager.activate(plugin);
      expect(
        runtime.views.getAll().map((item) => item.id),
        contains(CommercePOSPlugin.terminalViewId),
      );
      expect(
        runtime.navigation
            .itemsForGroup(BuiltInNavigationGroups.operations.id)
            .map((item) => item.id),
        contains(CommercePOSPlugin.terminalNavigationId),
      );

      await manager.deactivate(CommercePOSPlugin.pluginId);
      expect(runtime.views.getAll(), isEmpty);
      expect(
        runtime.navigation.itemsForGroup(BuiltInNavigationGroups.operations.id),
        isEmpty,
      );
    });
  });
}

class _Terminal implements POSTerminalPort {
  @override
  Future<POSTerminalSnapshot> readCurrent() async => POSTerminalSnapshot(
        terminalId: 'terminal-1',
        displayName: 'Front counter',
        registerLabel: 'Register 1',
        statusLabel: 'Ready',
        canStartSale: true,
      );

  @override
  Future<void> startSale({required String terminalId}) async {}
}
