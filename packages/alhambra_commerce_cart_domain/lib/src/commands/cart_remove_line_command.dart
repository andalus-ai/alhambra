/// Revision-checked removal of one existing cart line.
final class CartRemoveLineCommand {
  CartRemoveLineCommand({
    required this.lineId,
    required this.expectedRevision,
    required this.idempotencyKey,
  }) {
    if (lineId.trim().isEmpty || lineId != lineId.trim()) {
      throw ArgumentError.value(lineId, 'lineId', 'Must be a stable ID.');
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
  final int expectedRevision;
  final String idempotencyKey;
}
