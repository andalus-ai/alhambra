import 'package:alhambra/core/demo/demo_data_namespace_reader.dart';
import 'package:alhambra/core/demo/demo_data_store.dart';
import 'package:alhambra/core/demo/demo_plugin_composition.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter_test/flutter_test.dart';

final class _MemoryDemoDataStore implements DemoDataStore {
  @override
  Object? read(String key) => null;

  @override
  Iterable<String> get keys => const [];

  @override
  Future<void> write(String key, Object value) async {}

  @override
  Future<void> delete(String key) async {}

  @override
  Future<void> clear() async {}
}

final class _Plugin implements AlhambraPlugin {
  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: 'test.domain',
        name: 'Test domain',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {}

  @override
  Future<void> deactivate(PluginContext context) async {}
}

void main() {
  test('demo factory is evaluated only for demo profile', () {
    final configured = _Plugin();
    var factoryCalls = 0;

    final production = selectDomainPluginsForProfile(
      demoProfile: false,
      configuredPlugins: [configured],
      demoFixtureReader: null,
      demoPluginFactory: (_) {
        factoryCalls++;
        return [_Plugin()];
      },
    );

    expect(production, [configured]);
    expect(factoryCalls, 0);

    final demoReader = DemoDataNamespaceReader(_MemoryDemoDataStore());
    final demoPlugin = _Plugin();
    final demo = selectDomainPluginsForProfile(
      demoProfile: true,
      configuredPlugins: [configured],
      demoFixtureReader: demoReader,
      demoPluginFactory: (receivedReader) {
        factoryCalls++;
        expect(identical(receivedReader, demoReader), isTrue);
        return [demoPlugin];
      },
    );

    expect(demo, [configured, demoPlugin]);
    expect(factoryCalls, 1);
  });

  test('demo profile without its read-only fixture reader fails closed', () {
    expect(
      () => selectDomainPluginsForProfile(
        demoProfile: true,
        configuredPlugins: const [],
        demoFixtureReader: null,
      ),
      throwsStateError,
    );
  });
}
