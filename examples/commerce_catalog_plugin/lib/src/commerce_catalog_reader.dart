import 'commerce_catalog_product.dart';

/// Host-provided, read-only port for catalog presentation.
abstract interface class CommerceCatalogReader {
  /// Returns products visible to the current host workspace and user.
  ///
  /// Implementations must enforce tenant, workspace and authorization scope.
  Future<List<CommerceCatalogProduct>> readProducts({int limit = 50});
}

/// Query callback implemented by the host's authorized Product/Catalog service.
typedef CommerceCatalogProductQuery = Future<List<CommerceCatalogProduct>>
    Function({required int limit});

/// Bounded adapter between the plugin port and a host-owned query service.
///
/// This adapter deliberately knows nothing about repositories, database
/// schemas, tenant identity or authorization. Those concerns stay inside the
/// injected query implementation.
final class CommerceCatalogReaderAdapter implements CommerceCatalogReader {
  CommerceCatalogReaderAdapter({required CommerceCatalogProductQuery query})
      : _query = query;

  static const maximumPageSize = 100;

  final CommerceCatalogProductQuery _query;

  @override
  Future<List<CommerceCatalogProduct>> readProducts({int limit = 50}) async {
    if (limit < 1 || limit > maximumPageSize) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and $maximumPageSize.',
      );
    }
    final products = await _query(limit: limit);
    final ids = <String>{};
    for (final product in products) {
      if (product.id.trim().isEmpty || !ids.add(product.id)) {
        throw StateError(
          'Catalog query returned an empty or duplicate product ID.',
        );
      }
    }
    return List<CommerceCatalogProduct>.unmodifiable(products);
  }
}
