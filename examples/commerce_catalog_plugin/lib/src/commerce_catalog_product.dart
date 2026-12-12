/// Read model projected from the host's Product/Catalog capabilities.
///
/// This deliberately contains no persistence or Product-domain implementation.
final class CommerceCatalogProduct {
  const CommerceCatalogProduct({
    required this.id,
    required this.name,
    this.sku,
    this.description,
    this.priceLabel,
    this.isAvailable = true,
  });

  final String id;
  final String name;
  final String? sku;
  final String? description;

  /// A host-formatted price label; currency and pricing policy stay host-owned.
  final String? priceLabel;
  final bool isAvailable;
}
