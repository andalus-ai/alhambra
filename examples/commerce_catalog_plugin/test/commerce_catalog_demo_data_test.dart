import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:commerce_catalog_plugin/commerce_catalog_plugin.dart';
import 'package:flutter_test/flutter_test.dart';

final class _NoopCatalogReader implements CommerceCatalogReader {
  @override
  Future<CommerceCatalogPage<CommerceCatalogProduct>> readPage(
    CommerceCatalogPageRequest request,
  ) async => CommerceCatalogPage(items: const []);
}

void main() {
  test('catalog plugin contributes deterministic synthetic demo products', () {
    final plugin = CommerceCatalogPlugin(reader: _NoopCatalogReader());

    expect(plugin.demoDataContributorId, plugin.metadata.id);
    expect(plugin.demoDataSchemaVersion, 1);
    expect(
      plugin.demoDataFixtures.map((fixture) => fixture.id),
      [
        'product-arabica-001',
        'product-tea-001',
        'product-pastry-001',
      ],
    );

    final fixtures = plugin.demoDataFixtures;
    expect(fixtures.map((fixture) => fixture.data['id']).toSet(), hasLength(3));
    for (final fixture in fixtures) {
      expect(fixture.data['kind'], 'catalog-product');
      expect(fixture.data['synthetic'], isTrue);
      expect(fixture.data['name'], isA<String>());
      expect(fixture.data['sku'], isA<String>());
      expect(fixture.data['priceLabel'], isA<String>());
      expect(fixture.data['isAvailable'], isA<bool>());
    }
  });

  test('catalog demo fixtures are immutable at the top level', () {
    final fixture = CommerceCatalogPlugin(
      reader: _NoopCatalogReader(),
    ).demoDataFixtures.first;

    expect(
      () => fixture.data['name'] = 'Changed',
      throwsUnsupportedError,
    );
  });
}
