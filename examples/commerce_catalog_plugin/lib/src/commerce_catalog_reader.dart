import 'commerce_catalog_product.dart';

/// Host-provided, read-only port for catalog presentation.
abstract interface class CommerceCatalogReader {
  /// Returns products visible to the current host workspace and user.
  ///
  /// Implementations must enforce tenant, workspace and authorization scope.
  Future<List<CommerceCatalogProduct>> readProducts({int limit = 50});
}
