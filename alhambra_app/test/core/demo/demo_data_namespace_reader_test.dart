import 'package:alhambra/core/demo/demo_data_namespace_reader.dart';
import 'package:alhambra/core/demo/demo_data_store.dart';
import 'package:flutter_test/flutter_test.dart';

final class _MemoryDemoDataStore implements DemoDataStore {
  final Map<String, Object> values = {};

  @override
  Object? read(String key) => values[key];

  @override
  Iterable<String> get keys => values.keys;

  @override
  Future<void> write(String key, Object value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> clear() async {
    values.clear();
  }
}

void main() {
  test(
    'reads only the selected plugin namespace in stable key order',
    () async {
      final store = _MemoryDemoDataStore()
        ..values['plugin/example.catalog/z-last'] = {
          'name': 'Last',
          'synthetic': true,
        }
        ..values['plugin/other.plugin/a-hidden'] = {
          'name': 'Hidden',
          'synthetic': true,
        }
        ..values['plugin/example.catalog/a-first'] = {
          'name': 'First',
          'synthetic': true,
        }
        ..values['__plugin_manifest__/example.catalog'] = {
          'schemaVersion': 1,
        };
      final reader = DemoDataNamespaceReader(store);

      final records = await reader.readFixtures(
        contributorId: 'example.catalog',
      );

      expect(records.map((record) => record['name']), ['First', 'Last']);
      expect(() => records.first['name'] = 'mutated', throwsUnsupportedError);
    },
  );;

  test('rejects non-synthetic records', () async {
    final store = _MemoryDemoDataStore()
      ..values['plugin/example.catalog/customer-1'] = {
        'name': 'Not synthetic',
        'synthetic': false,
      };

    await expectLater(
      DemoDataNamespaceReader(store).readFixtures(
        contributorId: 'example.catalog',
      ),
      throwsStateError,
    );
  });

  test(
    'rejects invalid namespace IDs and unbounded page sizes',
    () async {
      final reader = DemoDataNamespaceReader(_MemoryDemoDataStore());

      await expectLater(
        reader.readFixtures(contributorId: '../other'),
        throwsArgumentError,
      );
      await expectLater(
        reader.readFixtures(contributorId: 'example.catalog', limit: 101),
        throwsArgumentError,
      );
    },
  );;
}
