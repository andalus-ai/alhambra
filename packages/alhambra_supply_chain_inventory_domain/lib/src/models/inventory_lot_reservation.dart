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

/// Current lifecycle of a reservation.
enum InventoryLotReservationStatus { active, fulfilled, released }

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
    this.status = InventoryLotReservationStatus.active,
    this.fulfilledAt,
    this.releasedAt,
    this.releaseReason,
  }) : allocations = List<InventoryLotAllocation>.unmodifiable(allocations) {
    _requireText(id, 'id');
    _requireText(idempotencyKey, 'idempotencyKey');
    _requireText(productId, 'productId');
    _requireText(warehouseId, 'warehouseId');
    _requireText(unitCode, 'unitCode');
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
    if (status == InventoryLotReservationStatus.active &&
        (fulfilledAt != null || releasedAt != null || releaseReason != null)) {
      throw ArgumentError('An active reservation cannot have lifecycle metadata.');
    }
    if (status == InventoryLotReservationStatus.fulfilled &&
        (fulfilledAt == null || releasedAt != null || releaseReason != null)) {
      throw ArgumentError('A fulfilled reservation requires fulfilledAt and cannot have release metadata.');
    }
    if (status == InventoryLotReservationStatus.released &&
        (releasedAt == null || fulfilledAt != null)) {
      throw ArgumentError('A released reservation requires releasedAt.');
    }
    if (releaseReason != null && releaseReason!.trim().isEmpty) {
      throw ArgumentError.value(releaseReason, 'releaseReason', 'Must not be empty.');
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
  final InventoryLotReservationStatus status;
  final DateTime? fulfilledAt;
  final DateTime? releasedAt;
  final String? releaseReason;

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
