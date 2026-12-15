import 'inventory_quantity.dart';

/// Actual quantity reserved from one canonical lot.
final class InventoryLotAllocation {
  InventoryLotAllocation({
    required this.lotId,
    required this.quantity,
    required this.lotRevision,
    this.expiryAt,
  }) {
    if (lotId.trim().isEmpty) {
      throw ArgumentError.value(lotId, 'lotId', 'Must not be empty.');
    }
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
    if (lotRevision < 0) {
      throw ArgumentError.value(lotRevision, 'lotRevision', 'Must be >= 0.');
    }
  }

  final String lotId;
  final InventoryQuantity quantity;
  final int lotRevision;
  final DateTime? expiryAt;
}

/// Authoritative result returned after Inventory commits a reservation.
final class InventoryLotReservation {
  InventoryLotReservation({
    required this.id,
    required this.idempotencyKey,
    required this.productId,
    required this.warehouseId,
    required this.unitCode,
    required this.quantity,
    required List<InventoryLotAllocation> allocations,
    required this.createdAt,
  }) : allocations = List<InventoryLotAllocation>.unmodifiable(allocations) {
    _requireText(id, 'id');
    _requireText(idempotencyKey, 'idempotencyKey');
    _requireText(productId, 'productId');
    _requireText(warehouseId, 'warehouseId');
    _requireText(unitCode, 'unitCode');
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
    if (allocations.isEmpty) {
      throw ArgumentError.value(
        allocations,
        'allocations',
        'A committed reservation must contain allocations.',
      );
    }
    var total = InventoryQuantity(coefficient: 0, scale: quantity.scale);
    for (final allocation in allocations) {
      if (allocation.quantity.scale != quantity.scale) {
        throw ArgumentError('Allocation quantity scales must match.');
      }
      total = total.add(allocation.quantity);
    }
    if (total != quantity) {
      throw ArgumentError('Allocation total must equal reserved quantity.');
    }
  }

  final String id;
  final String idempotencyKey;
  final String productId;
  final String warehouseId;
  final String unitCode;
  final InventoryQuantity quantity;
  final List<InventoryLotAllocation> allocations;
  final DateTime createdAt;

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
