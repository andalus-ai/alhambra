import 'package:alhambra/core/demo/demo_data_service.dart';
import 'package:alhambra/core/demo/demo_data_store.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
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
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<void> clear() async {
    values.clear();
  }
}

final class _CatalogContributor implements DemoDataContributor {
  _CatalogContributor({this.version = 1, this.name = 'Demo item'});

  final int version;
  final String name;

  @override
  String get demoDataContributorId => 'example.catalog';

  @override
  int get demoDataSchemaVersion => version;

  @override
  List<DemoDataFixture> get demoDataFixtures => [
        DemoDataFixture(
          id: 'item-001',
          data: {
            'kind': 'catalog-item',
            'name': name,
            'synthetic': true,
          },
        ),
      ];
}

final class _InvalidContributor implements DemoDataContributor {
  @override
  String get demoDataContributorId => 'example.invalid';

  @override
  int get demoDataSchemaVersion => 1;

  @override
  List<DemoDataFixture> get demoDataFixtures => [
        DemoDataFixture(
          id: 'real-record',
          data: {'kind': 'customer', 'name': 'Real person'},
        ),
      ];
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

      expect(store.values.length, 8);
      expect(
        (store.values['fixture/user-demo-admin'] as Map)['displayName'],
        'Demo Administrator',
      );
    });

    test('rebuilds an interrupted seed without manifest', () async {
      await store.write('fixture/partial', {'incomplete': true});

      expect(await service.seedIfEmpty(), isTrue);
      expect(store.values.containsKey('fixture/partial'), isFalse);
      expect(store.values.length, 8);
    });


    test('host schema upgrade preserves selected plugin data', () async {
      await store.write('__manifest__', {
        'schemaVersion': 1,
        'seedId': 'alhambra-demo-v1',
        'fixtureCount': 6,
      });
      await store.write('fixture/old-host-record', {'synthetic': true});
      await store.write(
        'plugin/example.catalog/item-001',
        {'name': 'Plugin edit', 'synthetic': true},
      );
      await store.write('__plugin_manifest__/example.catalog', {
        'schemaVersion': 1,
        'fixtureCount': 1,
      });
      await store.write('__contributors__', ['example.catalog']);

      final upgraded = DemoDataService(
        store,
        contributors: [_CatalogContributor()],
      );
      await upgraded.seedIfEmpty();

      expect(store.values.containsKey('fixture/old-host-record'), isFalse);
      expect(
        (store.values['plugin/example.catalog/item-001'] as Map)['name'],
        'Plugin edit',
      );
    });

    test('refuses to downgrade a newer host schema', () async {
      await store.write('__manifest__', {
        'schemaVersion': DemoDataService.schemaVersion + 1,
        'seedId': 'future',
      });

      await expectLater(service.seedIfEmpty(), throwsStateError);
    });

    test('seeds plugin-owned fixtures in a namespaced store', () async {
      final pluginService = DemoDataService(
        store,
        contributors: [_CatalogContributor()],
      );

      expect(await pluginService.seedIfEmpty(), isTrue);
      expect(
        (store.values['plugin/example.catalog/item-001'] as Map)['name'],
        'Demo item',
      );
      expect(
        store.values['__plugin_manifest__/example.catalog'],
        {'schemaVersion': 1, 'fixtureCount': 1},
      );
    });

    test('plugin fixtures remain idempotent across restarts', () async {
      await DemoDataService(
        store,
        contributors: [_CatalogContributor()],
      ).seedIfEmpty();
      await store.write(
        'plugin/example.catalog/item-001',
        {'name': 'User edited', 'synthetic': true},
      );

      expect(
        await DemoDataService(
          store,
          contributors: [_CatalogContributor()],
        ).seedIfEmpty(),
        isFalse,
      );
      expect(
        (store.values['plugin/example.catalog/item-001'] as Map)['name'],
        'User edited',
      );
    });

    test('plugin schema bump replaces only that plugin namespace', () async {
      await DemoDataService(
        store,
        contributors: [_CatalogContributor()],
      ).seedIfEmpty();
      await store.write(
        'plugin/other.plugin/keep',
        {'value': true},
      );

      await DemoDataService(
        store,
        contributors: [
          _CatalogContributor(version: 2, name: 'Updated item'),
        ],
      ).seedIfEmpty();

      expect(
        (store.values['plugin/example.catalog/item-001'] as Map)['name'],
        'Updated item',
      );
      expect(store.values['plugin/other.plugin/keep'], {'value': true});
    });

    test('removed plugin contribution is reconciled from demo storage',
        () async {
      await DemoDataService(
        store,
        contributors: [_CatalogContributor()],
      ).seedIfEmpty();

      await DemoDataService(store).seedIfEmpty();

      expect(
        store.values.containsKey('plugin/example.catalog/item-001'),
        isFalse,
      );
      expect(
        store.values.containsKey('__plugin_manifest__/example.catalog'),
        isFalse,
      );
    });

    test('rejects non-synthetic plugin fixtures before storage changes',
        () async {
      await expectLater(
        DemoDataService(
          store,
          contributors: [_InvalidContributor()],
        ).seedIfEmpty(),
        throwsArgumentError,
      );
      expect(store.values, isEmpty);
    });

    test('reset restores selected plugin fixtures', () async {
      final pluginService = DemoDataService(
        store,
        contributors: [_CatalogContributor()],
      );
      await pluginService.seedIfEmpty();
      await store.write(
        'plugin/example.catalog/item-001',
        {'name': 'Changed', 'synthetic': true},
      );

      await pluginService.reset();

      expect(
        (store.values['plugin/example.catalog/item-001'] as Map)['name'],
        'Demo item',
      );
    });
  });
}
