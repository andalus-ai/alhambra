import 'package:commerce_catalog_plugin/commerce_catalog_plugin.dart';

import 'demo_data_store.dart';

/// Host-owned adapter that projects one plugin's demo namespace into Catalog.
///
/// It deliberately reads only the dedicated demo store. It is never selected
/// for staging or production; those profiles inject their authorized reader.
final class DemoCommerceCatalogReader implements CommerceCatalogReader {
  DemoCommerceCatalogReader(this._store);

  static const contributorId = CommerceCatalogPlugin.pluginId;
  static const _namespacePrefix = 'plugin/$contributorId/';

  final DemoDataStore _store;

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

    final keys = _store.keys
        .where((key) => key.startsWith(_namespacePrefix))
        .toList()
      ..sort();
    final products = <CommerceCatalogProduct>[];

    for (final key in keys.take(limit)) {
      final raw = _store.read(key);
      if (raw is! Map) {
        throw StateError('Demo catalog fixture $key is not a record.');
      }
      final record = <String, Object?>{};
      for (final entry in raw.entries) {
        if (entry.key is! String) {
          throw StateError('Demo catalog fixture $key has a non-string key.');
        }
        record[entry.key as String] = entry.value;
      }

      final id = _requiredString(record, 'id', key);
      final name = _requiredString(record, 'name', key);
      if (record['synthetic'] != true ||
          record['kind'] != 'catalog-product') {
        throw StateError('Demo catalog fixture $key has an invalid type.');
      }
      final sku = _optionalString(record, 'sku', key);
      final description = _optionalString(record, 'description', key);
      final priceLabel = _optionalString(record, 'priceLabel', key);
      final availability = record['isAvailable'];
      if (availability is! bool) {
        throw StateError('Demo catalog fixture $key has invalid availability.');
      }

      products.add(
        CommerceCatalogProduct(
          id: id,
          name: name,
          sku: sku,
          description: description,
          priceLabel: priceLabel,
          isAvailable: availability,
        ),
      );
    }

    return List.unmodifiable(products);
  }

  String _requiredString(Map<String, Object?> record, String field, String key) {
    final value = record[field];
    if (value is! String || value.trim().isEmpty) {
      throw StateError('Demo catalog fixture $key has invalid $field.');
    }
    return value;
  }

  String? _optionalString(
    Map<String, Object?> record,
    String field,
    String key,
  ) {
    final value = record[field];
    if (value == null) return null;
    if (value is! String) {
      throw StateError('Demo catalog fixture $key has invalid $field.');
    }
    return value;
  }
}

/// Convenience factory for an explicitly selected demo-profile Catalog plugin.
CommerceCatalogPlugin createDemoCommerceCatalogPlugin(DemoDataStore store) {
  return CommerceCatalogPlugin(reader: DemoCommerceCatalogReader(store));
}
