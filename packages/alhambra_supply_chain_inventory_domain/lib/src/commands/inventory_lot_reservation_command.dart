import '../models/inventory_quantity.dart';

/// Allocation strategy requested by the trusted Inventory application.
enum InventoryLotAllocationPolicy {
  firstExpiryFirstOut('fefo');

  const InventoryLotAllocationPolicy(this.code);

  /// Stable fingerprint identifier for this allocation policy.
  final String code;
}

/// Idempotent request to reserve a quantity across eligible lots.
///
/// The adapter must re-read and validate lot state inside the same transaction
/// that commits reservation balances. Client-side lot snapshots are advisory.
final class InventoryLotReservationCommand {
  InventoryLotReservationCommand({
    required this.idempotencyKey,
    required this.productId,
    required this.warehouseId,
    required this.unitCode,
    required this.quantity,
    required this.requestedAt,
    this.policy = InventoryLotAllocationPolicy.firstExpiryFirstOut,
  }) {
    _requireText(idempotencyKey, 'idempotencyKey');
    _requireText(productId, 'productId');
    _requireText(warehouseId, 'warehouseId');
    _requireText(unitCode, 'unitCode');
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
  }

  final String idempotencyKey;
  final String productId;
  final String warehouseId;
  final String unitCode;
  final InventoryQuantity quantity;
  final DateTime requestedAt;
  final InventoryLotAllocationPolicy policy;

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
