import '../commands/inventory_stock_movement_command.dart';
import 'inventory_quantity.dart';

/// Immutable ledger entry; before/after quantities are exact and auditable.
final class InventoryStockMovement {
  const InventoryStockMovement({
    required this.id,
    required this.lotId,
    required this.type,
    required this.quantity,
    required this.beforeQuantity,
    required this.afterQuantity,
    required this.reasonCode,
    required this.sourceReference,
    required this.occurredAt,
    required this.recordedAt,
    required this.lotRevision,
  });

  final String id;
  final String lotId;
  final InventoryStockMovementType type;
  final InventoryQuantity quantity;
  final InventoryQuantity beforeQuantity;
  final InventoryQuantity afterQuantity;
  final String reasonCode;
  final String sourceReference;
  final DateTime occurredAt;
  final DateTime recordedAt;
  final int lotRevision;
}
