import 'inventory_quantity.dart';

/// Quantity consumed from one of the reservation's original lot allocations.
final class InventoryLotFulfillmentAllocation {
  InventoryLotFulfillmentAllocation({
    required this.lotId,
    required this.quantity,
    required this.lotRevision,
    required this.movementId,
  }) {
    if (lotId.trim().isEmpty || movementId.trim().isEmpty) {
      throw ArgumentError('Lot and movement identifiers must not be empty.');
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
  final String movementId;
}

/// Immutable result of one committed partial or complete fulfillment.
final class InventoryLotReservationFulfillment {
  InventoryLotReservationFulfillment({
    required this.id,
    required this.reservationId,
    required this.idempotencyKey,
    required this.quantity,
    required List<InventoryLotFulfillmentAllocation> allocations,
    required this.occurredAt,
    required this.recordedAt,
    required this.remainingQuantity,
    required this.isComplete,
  }) : allocations = List.unmodifiable(allocations) {
    if (id.trim().isEmpty || reservationId.trim().isEmpty ||
        idempotencyKey.trim().isEmpty) {
      throw ArgumentError('Fulfillment identifiers must not be empty.');
    }
    if (quantity.isZero || remainingQuantity.coefficient < 0) {
      throw ArgumentError('Fulfilled quantity must be positive and remaining non-negative.');
    }
    if (allocations.isEmpty) {
      throw ArgumentError('A fulfillment must contain at least one lot allocation.');
    }
    var sum = InventoryQuantity(coefficient: 0, scale: quantity.scale);
    for (final allocation in allocations) {
      if (allocation.quantity.scale != quantity.scale) {
        throw ArgumentError('Fulfillment allocation scales must match.');
      }
      sum = sum.add(allocation.quantity);
    }
    if (sum != quantity || remainingQuantity.scale != quantity.scale) {
      throw ArgumentError('Fulfillment allocations and remaining quantity must reconcile.');
    }
  }

  final String id;
  final String reservationId;
  final String idempotencyKey;
  final InventoryQuantity quantity;
  final List<InventoryLotFulfillmentAllocation> allocations;
  final DateTime occurredAt;
  final DateTime recordedAt;
  final InventoryQuantity remainingQuantity;
  final bool isComplete;
}
