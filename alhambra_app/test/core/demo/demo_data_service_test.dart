import 'package:alhambra/core/demo/demo_data_service.dart';
import 'package:alhambra/core/demo/demo_data_store.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryDemoDataStore implements DemoDataStore {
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
  Future<void> clear() async {
    values.clear();
  }
}

void main() {
  group('DemoDataService', () {
    late _MemoryDemoDataStore store;
    late DemoDataService service;

    setUp(() {
      store = _MemoryDemoDataStore();
      service = DemoDataService(store);
    });

    test('seeds deterministic synthetic fixtures and manifest', () async {
      expect(await service.seedIfEmpty(), isTrue);
      expect(service.fixtureCount, 6);
      expect(store.values['__manifest__'], {
        'schemaVersion': DemoDataService.schemaVersion,
        'seedId': DemoDataService.seedId,
        'fixtureCount': 6,
      });
      expect(
        (store.values['fixture/user-demo-admin'] as Map)['email'],
        'admin@example.invalid',
      );
    });

    test('ordinary restart preserves demo edits', () async {
      await service.seedIfEmpty();
      await store.write(
        'fixture/user-demo-admin',
        {'displayName': 'Changed'},
      );

      expect(await service.seedIfEmpty(), isFalse);
      expect(
        (store.values['fixture/user-demo-admin'] as Map)['displayName'],
        'Changed',
      );
    });

    test('reset clears its dedicated store and restores fixtures', () async {
      await service.seedIfEmpty();
      await store.write(
        'fixture/user-demo-admin',
        {'displayName': 'Changed'},
      );

      await service.reset();

      expect(store.values.length, 7);
      expect(
        (store.values['fixture/user-demo-admin'] as Map)['displayName'],
        'Demo Administrator',
      );
    });

    test('rebuilds an interrupted seed without manifest', () async {
      await store.write('fixture/partial', {'incomplete': true});

      expect(await service.seedIfEmpty(), isTrue);
      expect(store.values.containsKey('fixture/partial'), isFalse);
      expect(store.values.length, 7);
    });

    test('refuses to downgrade a newer schema', () async {
      await store.write('__manifest__', {
        'schemaVersion': DemoDataService.schemaVersion + 1,
        'seedId': 'future',
      });

      await expectLater(service.seedIfEmpty(), throwsStateError);
    });
  });
}
