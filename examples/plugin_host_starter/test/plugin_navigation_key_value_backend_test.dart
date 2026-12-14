import 'package:alhambra_data/alhambra_data.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/plugin_navigation_preference_store.dart';

void main() {
  test('shared KeyValueStore backend preserves versioned navigation values', () async {
    final storage = InMemoryKeyValueStore();
    final backend = KeyValueStorePluginNavigationPreferenceBackend(storage);
    final store = VersionedPluginNavigationPreferenceStore(backend);
    const key = 'alhambra.plugin-navigation.v1/workspace/workspace-a';
    const destination =
        '/workspaces/workspace-a/plugins/example.plugin/example.destination';

    await store.write(key, destination);

    expect(await store.read(key), destination);
    expect(
      await storage.read(
        'alhambra.plugin-navigation/${Uri.encodeComponent(key)}',
      ),
      contains('"schemaVersion":2'),
    );

    await store.remove(key);
    expect(await store.read(key), isNull);
  });

  test('backend does not rewrite keys or swallow storage failures', () async {
    final storage = _FailingStore();
    final backend = KeyValueStorePluginNavigationPreferenceBackend(storage);

    await expectLater(backend.read('host-key'), throwsStateError);
    await expectLater(backend.write('host-key', 'value'), throwsStateError);
    await expectLater(backend.remove('host-key'), throwsStateError);
  });
}

final class _FailingStore implements KeyValueStore {
  @override
  Future<String?> read(String key) async => throw StateError('read failed');

  @override
  Future<void> write(String key, String value) async =>
      throw StateError('write failed');

  @override
  Future<void> remove(String key) async => throw StateError('remove failed');
}
