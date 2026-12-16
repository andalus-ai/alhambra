import '../models/inventory_quantity.dart';

enum InventoryStockMovementType {
  issue,
  waste,
  disposal,
  adjustmentIncrease,
  adjustmentDecrease,
}

/// Idempotent, revision-checked mutation of one existing lot's physical stock.
final class InventoryStockMovementCommand {
  InventoryStockMovementCommand({
    required this.idempotencyKey,
    required this.lotId,
    required this.expectedRevision,
    required this.type,
    required this.quantity,
    required this.occurredAt,
    required this.reasonCode,
    required this.sourceReference,
  }) {
    _requireText(idempotencyKey, 'idempotencyKey');
    _requireText(lotId, 'lotId');
    _requireText(reasonCode, 'reasonCode');
    _requireText(sourceReference, 'sourceReference');
    if (expectedRevision < 0) {
      throw ArgumentError.value(expectedRevision, 'expectedRevision', 'Must be >= 0.');
    }
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be greater than zero.');
    }
  }

  final String idempotencyKey;
  final String lotId;
  final int expectedRevision;
  final InventoryStockMovementType type;
  final InventoryQuantity quantity;
  final DateTime occurredAt;
  final String reasonCode;
  final String sourceReference;

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
