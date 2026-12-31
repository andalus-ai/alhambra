/// Revision-checked removal of every line from a cart.
final class CartClearCommand {
  CartClearCommand({
    required this.expectedRevision,
    required this.idempotencyKey,
  }) {
    if (expectedRevision < 0) {
      throw ArgumentError.value(expectedRevision, 'expectedRevision',
          'Must not be negative.');
    }
    if (idempotencyKey.trim().isEmpty ||
        idempotencyKey != idempotencyKey.trim()) {
      throw ArgumentError.value(idempotencyKey, 'idempotencyKey',
          'Must be a stable key.');
    }
  }
  final int expectedRevision;
  final String idempotencyKey;
}
