/// Revision-checked quantity replacement for one existing cart line.
final class CartUpdateLineQuantityCommand {
  CartUpdateLineQuantityCommand({
    required this.lineId,
    required this.quantity,
    required this.expectedRevision,
    required this.idempotencyKey,
  }) {
    if (lineId.trim().isEmpty || lineId != lineId.trim()) {
      throw ArgumentError.value(lineId, 'lineId', 'Must be a stable ID.');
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
          'Must be a stable key.');
    }
  }
  final String lineId;
  final int quantity;
  final int expectedRevision;
  final String idempotencyKey;
}
