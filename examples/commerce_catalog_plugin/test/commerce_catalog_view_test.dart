import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime_core.dart';
import 'package:commerce_catalog_plugin/commerce_catalog_plugin.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeCatalogReader implements CommerceCatalogReader {
  _FakeCatalogReader(this.products);

  final List<CommerceCatalogProduct> products;
  int calls = 0;

  @override
  Future<List<CommerceCatalogProduct>> readProducts({int limit = 50}) async {
    calls++;
    return products.take(limit).toList();
  }
}

void main() {
  test('plugin metadata is stable and declares only catalog read', () {
    final plugin = CommerceCatalogPlugin(reader: _FakeCatalogReader([]));

    expect(plugin.metadata.id, CommerceCatalogPlugin.pluginId);
    expect(plugin.metadata.version, '0.1.0');
    expect(
      plugin.metadata.capabilities,
      [CommerceCatalogPlugin.capabilityCatalogRead],
    );
  });

  test('host activates and removes Catalog view and navigation contributions',
      () async {
    final runtime = ExtensionRuntime();
    final manager = PluginManager(runtime: runtime);
    final plugin = CommerceCatalogPlugin(reader: _FakeCatalogReader([]));

    await manager.activate(plugin);

    expect(manager.activePlugins, contains(plugin));
    expect(
      runtime.views.getAll().map((view) => view.id),
      contains(CommerceCatalogPlugin.viewId),
    );
    expect(
      runtime.navigation
          .itemsForGroup(BuiltInNavigationGroups.management.id)
          .map((item) => item.id),
      contains('andalus.commerce.catalog.navigation'),
    );

    await manager.deactivate(CommerceCatalogPlugin.pluginId);

    expect(manager.activePlugins, isEmpty);
    expect(
      runtime.views.getAll().map((view) => view.id),
      isNot(contains(CommerceCatalogPlugin.viewId)),
    );
    expect(
      runtime.navigation
          .itemsForGroup(BuiltInNavigationGroups.management.id)
          .map((item) => item.id),
      isNot(contains('andalus.commerce.catalog.navigation')),
    );
  });

  test('reader adapter enforces bounded pages and immutable results', () async {
    var receivedLimit = 0;
    final adapter = CommerceCatalogReaderAdapter(
      query: ({required limit}) async {
        receivedLimit = limit;
        return [
          const CommerceCatalogProduct(id: 'p-1', name: 'Coffee'),
        ];
      },
    );

    final products = await adapter.readProducts(limit: 12);

    expect(receivedLimit, 12);
    expect(products, hasLength(1));
    expect(
      () => products.add(const CommerceCatalogProduct(id: 'p-2', name: 'Tea')),
      throwsUnsupportedError,
    );
    await expectLater(adapter.readProducts(limit: 101), throwsArgumentError);
    await expectLater(adapter.readProducts(limit: 0), throwsArgumentError);
  });

  test('reader adapter rejects responses larger than the requested page',
      () async {
    final adapter = CommerceCatalogReaderAdapter(
      query: ({required limit}) async => [
        const CommerceCatalogProduct(id: 'p-1', name: 'Coffee'),
        const CommerceCatalogProduct(id: 'p-2', name: 'Tea'),
      ],
    );

    await expectLater(adapter.readProducts(limit: 1), throwsStateError);
  });

  test('reader adapter rejects duplicate or empty product identifiers',
      () async {
    final adapter = CommerceCatalogReaderAdapter(
      query: ({required limit}) async => [
        const CommerceCatalogProduct(id: 'duplicate', name: 'Coffee'),
        const CommerceCatalogProduct(id: 'duplicate', name: 'Tea'),
      ],
    );

    await expectLater(adapter.readProducts(), throwsStateError);
  });

  testWidgets('catalog view renders injected product read models',
      (tester) async {
    final reader = _FakeCatalogReader([
      const CommerceCatalogProduct(
        id: 'product-1',
        name: 'Arabica Coffee',
        sku: 'COF-001',
        priceLabel: 'Rp 85.000',
      ),
    ]);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CommerceCatalogView(reader: reader),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Arabica Coffee'), findsOneWidget);
    expect(find.text('SKU: COF-001'), findsOneWidget);
    expect(find.text('Rp 85.000'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
  });

  testWidgets('catalog view does not refetch on parent rebuild', (tester) async {
    final reader = _FakeCatalogReader([
      const CommerceCatalogProduct(id: 'product-1', name: 'Arabica Coffee'),
    ]);
    late StateSetter rebuildParent;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: StatefulBuilder(
          builder: (context, setState) {
            rebuildParent = setState;
            return CommerceCatalogView(reader: reader);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    rebuildParent(() {});
    await tester.pump();

    expect(reader.calls, 1);
  });

  testWidgets('catalog view renders an empty state', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CommerceCatalogView(reader: _FakeCatalogReader([])),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No catalog products available.'), findsOneWidget);
  });
}
