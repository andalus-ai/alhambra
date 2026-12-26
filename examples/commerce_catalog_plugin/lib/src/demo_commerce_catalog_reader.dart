import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'commerce_catalog_product.dart';
import 'commerce_catalog_plugin.dart';
import 'commerce_catalog_reader.dart';

/// Host callback for reading one plugin's already-authorized demo fixture page.
typedef CommerceCatalogDemoFixtureQuery = Future<List<Map<String, Object?>>>
    Function({required int limit});

/// Plugin-owned mapper from its serialized demo fixture schema to Catalog's
/// normal read model. The host supplies the namespace-scoped fixture query.
final class DemoCommerceCatalogReader implements CommerceCatalogReader {
  DemoCommerceCatalogReader({required this.query});

  final CommerceCatalogDemoFixtureQuery query;

  @override
  Future<List<CommerceCatalogProduct>> readProducts({int limit = 50}) async {
    if (limit < 1 || limit > CommerceCatalogReaderAdapter.maximumPageSize) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and '
            '${CommerceCatalogReaderAdapter.maximumPageSize}.',
      );
    }
    final records = await query(limit: limit);
    if (records.length > limit) {
      throw StateError('Demo fixture query returned too many records.');
    }

    final ids = <String>{};
    final products = <CommerceCatalogProduct>[];
    for (final record in records) {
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
    return List.unmodifiable(products);
  }

  String _requiredString(Map<String, Object?> record, String field) {
    final value = record[field];
    if (value is! String || value.trim().isEmpty) {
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
