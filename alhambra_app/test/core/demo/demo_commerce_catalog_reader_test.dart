import 'package:alhambra/core/demo/demo_data_namespace_reader.dart';
import 'package:alhambra/core/demo/demo_data_service.dart';
import 'package:alhambra/core/demo/demo_data_store.dart';
import 'package:alhambra/core/demo/demo_plugin_composition.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:commerce_catalog_plugin/commerce_catalog_plugin.dart';
import 'package:flutter/material.dart';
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

final class _ProductionCatalogReader implements CommerceCatalogReader {
  _ProductionCatalogReader(this.products);

  final List<CommerceCatalogProduct> products;
  int calls = 0;

  @override
  Future<List<CommerceCatalogProduct>> readProducts({int limit = 50}) async {
    calls++;
    return List.unmodifiable(products.take(limit));
  }
}

void main() {
  testWidgets(
    'demo profile selects host reader and displays plugin-contributed fixtures',
    (tester) async {
      final store = _MemoryDemoDataStore();
      final selected = selectDomainPluginsForProfile(
        demoProfile: true,
        configuredPlugins: const [],
        demoStore: store,
        demoPluginFactory: (demoStore) {
          final fixtureReader = DemoDataNamespaceReader(demoStore);
          return [
            createDemoCommerceCatalogPlugin(
              query: ({required limit}) => fixtureReader.readFixtures(
                contributorId: CommerceCatalogPlugin.pluginId,
                limit: limit,
              ),
            ),
          ];
        },
      );
      final catalogPlugin = selected.whereType<CommerceCatalogPlugin>().single;

      final demoService = DemoDataService(
        store,
        contributors: selected.whereType<DemoDataContributor>(),
      );
      await demoService.seedIfEmpty();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CommerceCatalogView(reader: catalogPlugin.reader),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Arabica Coffee'), findsOneWidget);
      expect(find.text('Jasmine Green Tea'), findsOneWidget);
      expect(find.text('Butter Croissant'), findsOneWidget);
      expect(find.text('Rp 85.000'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);
    },
  );

  testWidgets('production composition retains its injected catalog reader',
      (tester) async {
    final store = _MemoryDemoDataStore();
    final productionReader = _ProductionCatalogReader([
      const CommerceCatalogProduct(
        id: 'production-1',
        name: 'Authorized Production Product',
        sku: 'LIVE-001',
        priceLabel: 'Rp 125.000',
      ),
    ]);
    var demoFactoryCalls = 0;

    final selected = selectDomainPluginsForProfile(
      demoProfile: false,
      configuredPlugins: [
        CommerceCatalogPlugin(reader: productionReader),
      ],
      demoStore: null,
      demoPluginFactory: (_) {
        demoFactoryCalls++;
        return [
          createDemoCommerceCatalogPlugin(
            query: ({required limit}) async => const [],
          ),
        ];
      },
    );
    final catalogPlugin = selected.whereType<CommerceCatalogPlugin>().single;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CommerceCatalogView(reader: catalogPlugin.reader),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Authorized Production Product'), findsOneWidget);
    expect(find.text('Arabica Coffee'), findsNothing);
    expect(productionReader.calls, 1);
    expect(demoFactoryCalls, 0);
    expect(store.values, isEmpty);
  });

  test('demo composition requires the host demo store', () {
    expect(
      () => selectDomainPluginsForProfile(
        demoProfile: true,
        configuredPlugins: const [],
        demoStore: null,
      ),
      throwsStateError,
    );
  });
}
