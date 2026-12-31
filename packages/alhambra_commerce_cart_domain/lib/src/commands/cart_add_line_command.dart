/// Request to add a Product/variant reference to the current cart.
final class CartAddLineCommand {
  CartAddLineCommand({
    required this.productId,
    this.variantId,
    required this.quantity,
    required this.expectedRevision,
    required this.idempotencyKey,
    Map<String, String> attributes = const {},
  }) : attributes = Map.unmodifiable(attributes) {
    if (productId.trim().isEmpty || productId != productId.trim()) {
      throw ArgumentError.value(productId, 'productId', 'Must be a stable ID.');
    }
    if (variantId != null &&
        (variantId!.trim().isEmpty || variantId != variantId!.trim())) {
      throw ArgumentError.value(variantId, 'variantId', 'Must be a stable ID.');
    }
    if (quantity <= 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
    if (expectedRevision < 0) {
      throw ArgumentError.value(expectedRevision, 'expectedRevision',
          'Must not be negative.');
    }
    if (idempotencyKey.trim().isEmpty ||
        idempotencyKey != idempotencyKey.trim()) {
      throw ArgumentError.value(idempotencyKey, 'idempotencyKey',
          'Must be a stable non-empty key.');
    }
  }
  final String productId;
  final String? variantId;
  final int quantity;
  final int expectedRevision;
  final String idempotencyKey;
  final Map<String, String> attributes;
}
