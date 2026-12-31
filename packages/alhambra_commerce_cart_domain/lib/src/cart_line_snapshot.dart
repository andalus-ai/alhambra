/// Immutable reference to a Product/variant in a cart.
/// Product master data, price, tax and availability remain separately owned.
final class CartLineSnapshot {
  CartLineSnapshot({
    required this.id,
    required this.productId,
    this.variantId,
    required this.quantity,
    Map<String, String> attributes = const {},
  }) : attributes = Map.unmodifiable(attributes) {
    _requireStableId(id, 'id');
    _requireStableId(productId, 'productId');
    if (variantId != null) _requireStableId(variantId!, 'variantId');
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
    for (final entry in this.attributes.entries) {
      _requireStableId(entry.key, 'attribute key');
      if (entry.value.trim().isEmpty) {
        throw ArgumentError.value(entry.value, 'attribute value',
            'Must not be empty.');
      }
    }
  }

  final String id;
  final String productId;
  final String? variantId;
  final int quantity;
  final Map<String, String> attributes;
}

void _requireStableId(String value, String field) {
  if (value.trim().isEmpty || value != value.trim()) {
    throw ArgumentError.value(value, field,
        'Must be a non-empty stable identifier without surrounding whitespace.');
  }
}
