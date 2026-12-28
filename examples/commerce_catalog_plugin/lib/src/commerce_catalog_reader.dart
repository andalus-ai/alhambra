import 'commerce_catalog_product.dart';

/// A bounded, caller-filtered query for one Catalog page.
///
/// [cursor] is opaque: the plugin must not decode, construct or trust it.
/// The host query service binds it to the authenticated scope and query shape.
final class CommerceCatalogPageRequest {
  const CommerceCatalogPageRequest({
    this.limit = 50,
    this.searchTerm,
    this.categoryId,
    this.cursor,
  });

  final int limit;
  final String? searchTerm;
  final String? categoryId;
  final String? cursor;

  CommerceCatalogPageRequest validated() {
    if (limit < 1 || limit > CommerceCatalogReaderAdapter.maximumPageSize) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and '
            '${CommerceCatalogReaderAdapter.maximumPageSize}.',
      );
    }
    _validateOptionalFilter(searchTerm, 'searchTerm');
    _validateOptionalFilter(categoryId, 'categoryId');
    if (cursor != null && cursor!.trim().isEmpty) {
      throw ArgumentError.value(cursor, 'cursor', 'Must not be blank.');
    }
    return CommerceCatalogPageRequest(
      limit: limit,
      searchTerm: _normalize(searchTerm),
      categoryId: _normalize(categoryId),
      cursor: cursor,
    );
  }

  static void _validateOptionalFilter(String? value, String name) {
    if (value != null && value.trim().isEmpty) {
      throw ArgumentError.value(value, name, 'Must not be blank.');
    }
  }

  static String? _normalize(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}

/// A single page and its opaque continuation token.
final class CommerceCatalogPage<T> {
  CommerceCatalogPage({
    required List<T> items,
    this.nextCursor,
  }) : items = List<T>.unmodifiable(items);

  final List<T> items;
  final String? nextCursor;
}

/// Host-provided, read-only port for catalog presentation.
abstract interface class CommerceCatalogReader {
  /// Returns only records visible to the authenticated host scope.
  ///
  /// Implementations must enforce tenant, workspace, channel publication and
  /// authorization before returning data. The request contains filters only;
  /// it is never an authorization context.
  Future<CommerceCatalogPage<CommerceCatalogProduct>> readPage(
    CommerceCatalogPageRequest request,
  );
}

/// Query callback implemented by the host's authorized Product/Catalog service.
typedef CommerceCatalogProductQuery = Future<CommerceCatalogPage<CommerceCatalogProduct>>
    Function(CommerceCatalogPageRequest request);

/// Bounded adapter between the plugin port and a host-owned query service.
///
/// It validates pagination shape and projection integrity. It deliberately
/// knows nothing about repositories, database schemas, tenant identity or
/// authorization; those concerns stay inside the injected query implementation.
final class CommerceCatalogReaderAdapter implements CommerceCatalogReader {
  CommerceCatalogReaderAdapter({required this.query});

  static const maximumPageSize = 100;

  final CommerceCatalogProductQuery query;

  @override
  Future<CommerceCatalogPage<CommerceCatalogProduct>> readPage(
    CommerceCatalogPageRequest request,
  ) async {
    final validatedRequest = request.validated();
    final page = await query(validatedRequest);
    if (page.items.length > validatedRequest.limit) {
      throw StateError('Catalog query returned more products than requested.');
    }
    if (page.nextCursor != null && page.nextCursor!.trim().isEmpty) {
      throw StateError('Catalog query returned a blank continuation cursor.');
    }
    final ids = <String>{};
    for (final product in page.items) {
      if (product.id.trim().isEmpty ||
          product.id != product.id.trim() ||
          !ids.add(product.id)) {
        throw StateError(
          'Catalog query returned an empty or duplicate product ID.',
        );
      }
    }
    return CommerceCatalogPage(
      items: page.items,
      nextCursor: page.nextCursor,
    );
  }
}
