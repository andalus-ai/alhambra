import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime_core.dart';
import 'package:commerce_catalog_plugin/commerce_catalog_plugin.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeCatalogReader implements CommerceCatalogReader {
  _FakeCatalogReader(this.products);

  final List<CommerceCatalogProduct> products;
  int calls = 0;
  CommerceCatalogPageRequest? lastRequest;

  @override
  Future<CommerceCatalogPage<CommerceCatalogProduct>> readPage(
    CommerceCatalogPageRequest request,
  ) async {
    calls++;
    lastRequest = request;
    return CommerceCatalogPage(items: products.take(request.limit).toList());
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

  test('reader adapter forwards normalized filters and opaque cursor', () async {
    late CommerceCatalogPageRequest received;
    final adapter = CommerceCatalogReaderAdapter(
      query: (request) async {
        received = request;
        return CommerceCatalogPage(
          items: const [
            CommerceCatalogProduct(id: 'p-1', name: 'Coffee'),
          ],
          nextCursor: 'opaque-next',
        );
      },
    );

    final page = await adapter.readPage(
      const CommerceCatalogPageRequest(
        limit: 12,
        searchTerm: ' coffee ',
        categoryId: ' drinks ',
        cursor: 'opaque-prev',
      ),
    );

    expect(received.limit, 12);
    expect(received.searchTerm, 'coffee');
    expect(received.categoryId, 'drinks');
    expect(received.cursor, 'opaque-prev');
    expect(page.items, hasLength(1));
    expect(page.nextCursor, 'opaque-next');
    expect(
      () => page.items.add(
        const CommerceCatalogProduct(id: 'p-2', name: 'Tea'),
      ),
      throwsUnsupportedError,
    );
  });

  test('reader adapter rejects invalid page sizes and blank filters', () async {
    final adapter = CommerceCatalogReaderAdapter(
      query: (_) async => CommerceCatalogPage(items: const []),
    );

    await expectLater(
      adapter.readPage(const CommerceCatalogPageRequest(limit: 101)),
      throwsArgumentError,
    );
    await expectLater(
      adapter.readPage(const CommerceCatalogPageRequest(limit: 0)),
      throwsArgumentError,
    );
    await expectLater(
      adapter.readPage(const CommerceCatalogPageRequest(searchTerm: '  ')),
      throwsArgumentError,
    );
    await expectLater(
      adapter.readPage(const CommerceCatalogPageRequest(cursor: '  ')),
      throwsArgumentError,
    );
  });

  test('reader adapter rejects oversized pages, blank cursors and duplicate IDs',
      () async {
    final oversized = CommerceCatalogReaderAdapter(
      query: (_) async => CommerceCatalogPage(
        items: const [
          CommerceCatalogProduct(id: 'p-1', name: 'Coffee'),
          CommerceCatalogProduct(id: 'p-2', name: 'Tea'),
        ],
      ),
    );
    await expectLater(
      oversized.readPage(const CommerceCatalogPageRequest(limit: 1)),
      throwsStateError,
    );

    final blankCursor = CommerceCatalogReaderAdapter(
      query: (_) async => CommerceCatalogPage(
        items: const [],
        nextCursor: ' ',
      ),
    );
    await expectLater(blankCursor.readPage(const CommerceCatalogPageRequest()), throwsStateError);

    final duplicateIds = CommerceCatalogReaderAdapter(
      query: (_) async => CommerceCatalogPage(
        items: const [
          CommerceCatalogProduct(id: 'same', name: 'Coffee'),
          CommerceCatalogProduct(id: 'same', name: 'Tea'),
        ],
      ),
    );
    await expectLater(
      duplicateIds.readPage(const CommerceCatalogPageRequest()),
      throwsStateError,
    );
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
    expect(reader.lastRequest?.limit, 50);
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
