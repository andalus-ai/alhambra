import 'package:commerce_catalog_plugin/commerce_catalog_plugin.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeCatalogReader implements CommerceCatalogReader {
  _FakeCatalogReader(this.products);

  final List<CommerceCatalogProduct> products;

  @override
  Future<List<CommerceCatalogProduct>> readProducts({int limit = 50}) async =>
      products.take(limit).toList();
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
