import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime_core.dart';
import 'package:commerce_pos_hardware_plugin/commerce_pos_hardware_plugin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('POS hardware contracts', () {
    test('requires a stable device identity and label', () {
      expect(
        () => POSHardwareDeviceSnapshot(
          deviceId: ' ',
          deviceType: POSHardwareDeviceTypes.barcodeScanner,
          displayName: 'Counter scanner',
          statusLabel: 'Ready',
          available: true,
        ),
        throwsArgumentError,
      );
    });

    test('preserves whitespace in barcode payloads', () {
      final scan = POSBarcodeScan(
        value: '  payload with spaces  ',
        symbology: 'qrCode',
        scannedAt: DateTime.utc(2026),
      );

      expect(scan.value, '  payload with spaces  ');
    });

    test('requires idempotent, non-empty receipt print content', () {
      expect(
        () => POSReceiptPrintJob(idempotencyKey: 'job-1', lines: ['']),
        throwsArgumentError,
      );
    });

    test('cash drawer command requires host approval reference', () {
      expect(
        () => POSCashDrawerOpenCommand(
          operationId: 'open-1',
          approvalReference: ' ',
        ),
        throwsArgumentError,
      );
    });

    test('registers and cleans up the optional hardware status view', () async {
      final runtime = ExtensionRuntime();
      final manager = PluginManager(runtime: runtime);
      final plugin = CommercePOSHardwarePlugin(status: _Status());

      await manager.activate(plugin);
      expect(
        runtime.views.getAll().map((item) => item.id),
        contains(CommercePOSHardwarePlugin.viewId),
      );
      expect(
        runtime.navigation
            .itemsForGroup(BuiltInNavigationGroups.management.id)
            .map((item) => item.id),
        contains(CommercePOSHardwarePlugin.navigationId),
      );

      await manager.deactivate(CommercePOSHardwarePlugin.pluginId);
      expect(runtime.views.getAll(), isEmpty);
      expect(
        runtime.navigation.itemsForGroup(BuiltInNavigationGroups.management.id),
        isEmpty,
      );
    });
  });
}

class _Status implements POSHardwareStatusPort {
  @override
  Future<List<POSHardwareDeviceSnapshot>> readDevices() async => [
        POSHardwareDeviceSnapshot(
          deviceId: 'scanner-1',
          deviceType: POSHardwareDeviceTypes.barcodeScanner,
          displayName: 'Counter scanner',
          statusLabel: 'Ready',
          available: true,
        ),
      ];
}
