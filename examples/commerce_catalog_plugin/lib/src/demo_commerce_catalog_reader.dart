import 'commerce_catalog_product.dart';
import 'commerce_catalog_plugin.dart';
import 'commerce_catalog_reader.dart';

/// Host callback for reading one plugin's already-authorized demo fixture page.
typedef CommerceCatalogDemoFixtureQuery =
    Future<CommerceCatalogPage<Map<String, Object?>>> Function(
      CommerceCatalogPageRequest request,
    );

/// Plugin-owned mapper from serialized demo fixtures to Catalog's read model.
/// The host supplies the namespace-scoped fixture query.
final class DemoCommerceCatalogReader implements CommerceCatalogReader {
  DemoCommerceCatalogReader({required this.query});

  final CommerceCatalogDemoFixtureQuery query;

  @override
  Future<CommerceCatalogPage<CommerceCatalogProduct>> readPage(
    CommerceCatalogPageRequest request,
  ) async {
    final validatedRequest = request.validated();
    final page = await query(validatedRequest);
    if (page.items.length > validatedRequest.limit) {
      throw StateError('Demo fixture query returned too many records.');
    }
    if (page.nextCursor != null && page.nextCursor!.trim().isEmpty) {
      throw StateError('Demo fixture query returned a blank cursor.');
    }

    final ids = <String>{};
    final products = <CommerceCatalogProduct>[];
    for (final record in page.items) {
      final id = _requiredString(record, 'id');
      final name = _requiredString(record, 'name');
      if (!ids.add(id)) {
        throw StateError('Demo catalog contains duplicate product IDs.');
      }
      if (record['synthetic'] != true ||
          record['kind'] != 'catalog-product') {
        throw StateError('Demo catalog fixture has an invalid record type.');
      }
      final availability = record['isAvailable'];
      if (availability is! bool) {
        throw StateError('Demo catalog fixture has invalid availability.');
      }
      products.add(
        CommerceCatalogProduct(
          id: id,
          name: name,
          sku: _optionalString(record, 'sku'),
          description: _optionalString(record, 'description'),
          priceLabel: _optionalString(record, 'priceLabel'),
          isAvailable: availability,
        ),
      );
    }
    return CommerceCatalogPage(
      items: products,
      nextCursor: page.nextCursor,
    );
  }

  String _requiredString(Map<String, Object?> record, String field) {
    final value = record[field];
    if (value is! String || value.trim().isEmpty || value != value.trim()) {
      throw StateError('Demo catalog fixture has invalid $field.');
    }
    return value;
  }

  String? _optionalString(Map<String, Object?> record, String field) {
    final value = record[field];
    if (value == null) return null;
    if (value is! String) {
      throw StateError('Demo catalog fixture has invalid $field.');
    }
    return value;
  }
}

/// Convenience factory for an explicitly selected demo-profile Catalog plugin.
CommerceCatalogPlugin createDemoCommerceCatalogPlugin({
  required CommerceCatalogDemoFixtureQuery query,
}) {
  return CommerceCatalogPlugin(
    reader: DemoCommerceCatalogReader(query: query),
  );
}
