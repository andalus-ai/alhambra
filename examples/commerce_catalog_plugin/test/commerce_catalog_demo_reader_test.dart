import 'package:commerce_catalog_plugin/commerce_catalog_plugin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('demo reader maps host-scoped fixture pages to catalog pages', () async {
    late CommerceCatalogPageRequest received;
    final reader = DemoCommerceCatalogReader(
      query: (request) async {
        received = request;
        return CommerceCatalogPage(
          items: [
            {
              'kind': 'catalog-product',
              'id': 'demo-1',
              'name': 'Coffee',
              'synthetic': true,
              'isAvailable': true,
            },
          ],
          nextCursor: 'next',
        );
      },
    );

    final page = await reader.readPage(
      const CommerceCatalogPageRequest(searchTerm: 'coffee', limit: 7),
    );

    expect(received.searchTerm, 'coffee');
    expect(received.limit, 7);
    expect(page.items.single.name, 'Coffee');
    expect(page.nextCursor, 'next');
  });

  test('demo reader rejects non-synthetic or malformed fixture records',
      () async {
    final reader = DemoCommerceCatalogReader(
      query: (_) async => CommerceCatalogPage(
        items: [
          {
            'kind': 'catalog-product',
            'id': 'demo-1',
            'name': 'Coffee',
            'synthetic': false,
            'isAvailable': true,
          },
        ],
      ),
    );

    await expectLater(
      reader.readPage(const CommerceCatalogPageRequest()),
      throwsStateError,
    );
  });
}
