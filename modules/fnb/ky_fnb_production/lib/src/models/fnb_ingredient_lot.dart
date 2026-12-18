/// Inventory lifecycle state supplied by the authoritative Inventory adapter.
enum FnbIngredientLotStatus { released, quarantined, recalled, depleted }

class FnbIngredientLot {
  const FnbIngredientLot({
    required this.id, required this.productId, required this.warehouseId,
    required this.lotCode, required this.unit, required this.availableQuantity,
    required this.receivedAt, required this.status, this.expiryAt, this.bestBeforeAt,
    this.supplierId, this.supplierReference,
  });
  final String id;
  final String productId;
  final String warehouseId;
  final String lotCode;
  final String unit;
  final double availableQuantity;
  final DateTime receivedAt;
  final DateTime? expiryAt;
  final DateTime? bestBeforeAt;
  final FnbIngredientLotStatus status;
  final String? supplierId;
  final String? supplierReference;

  bool isEligibleAt(DateTime instant) =>
      status == FnbIngredientLotStatus.released &&
      availableQuantity > 0 &&
      (expiryAt == null || expiryAt.isAfter(instant));
}

class FnbLotAllocation {
  const FnbLotAllocation({required this.lotId, required this.lotCode, required this.quantity, required this.unit, required this.expiryAt});
  final String lotId;
  final String lotCode;
  final double quantity;
  final String unit;
  final DateTime? expiryAt;
}

class FnbLotAllocationPlan {
  FnbLotAllocationPlan._({required this.productId, required this.warehouseId, required this.requestedQuantity, required this.unit, required this.asOf, required this.allocations});

  factory FnbLotAllocationPlan.fefo({
    required String productId, required String warehouseId, required double requestedQuantity,
    required String unit, required DateTime asOf, required Iterable<FnbIngredientLot> lots,
  }) {
    if (productId.trim().isEmpty || warehouseId.trim().isEmpty || unit.trim().isEmpty) throw ArgumentError('Product, warehouse and unit are required.');
    if (!requestedQuantity.isFinite || requestedQuantity <= 0) throw ArgumentError.value(requestedQuantity, 'requestedQuantity');
    final candidates = <FnbIngredientLot>[];
    final seen = <String>{};
    for (final lot in lots) {
      if (!seen.add(lot.id)) throw ArgumentError('Duplicate lot ID: ${lot.id}');
      if (lot.id.trim().isEmpty || lot.lotCode.trim().isEmpty || lot.productId.trim().isEmpty || lot.warehouseId.trim().isEmpty || lot.unit.trim().isEmpty || !lot.availableQuantity.isFinite || lot.availableQuantity < 0) throw ArgumentError('Invalid lot snapshot.');
      if (lot.productId == productId && lot.warehouseId == warehouseId && lot.unit == unit && lot.isEligibleAt(asOf)) candidates.add(lot);
    }
    candidates.sort((a, b) {
      if (a.expiryAt == null && b.expiryAt != null) return 1;
      if (a.expiryAt != null && b.expiryAt == null) return -1;
      final expiry = a.expiryAt?.compareTo(b.expiryAt!) ?? 0;
      if (expiry != 0) return expiry;
      final received = a.receivedAt.compareTo(b.receivedAt);
      return received != 0 ? received : a.id.compareTo(b.id);
    });
    var remaining = requestedQuantity;
    final allocations = <FnbLotAllocation>[];
    for (final lot in candidates) {
      if (remaining <= 0) break;
      final quantity = remaining < lot.availableQuantity ? remaining : lot.availableQuantity;
      if (quantity > 0) {
        allocations.add(FnbLotAllocation(lotId: lot.id, lotCode: lot.lotCode, quantity: quantity, unit: unit, expiryAt: lot.expiryAt));
        remaining -= quantity;
      }
    }
    if (remaining > 1e-9) throw StateError('Insufficient eligible lot quantity; no partial allocation plan was produced.');
    return FnbLotAllocationPlan._(productId: productId, warehouseId: warehouseId, requestedQuantity: requestedQuantity, unit: unit, asOf: asOf, allocations: List.unmodifiable(allocations));
  }

  final String productId;
  final String warehouseId;
  final double requestedQuantity;
  final String unit;
  final DateTime asOf;
  final List<FnbLotAllocation> allocations;
}

class FnbLotDispositionLine {
  const FnbLotDispositionLine({required this.lotId, required this.productId, required this.usedQuantity, required this.wastedQuantity, required this.unit});
  final String lotId;
  final String productId;
  final double usedQuantity;
  final double wastedQuantity;
  final String unit;
}

class FnbProductionLotDisposition {
  const FnbProductionLotDisposition({required this.idempotencyKey, required this.batchId, required this.recipeRevision, required this.warehouseId, required this.reservationId, required this.occurredAt, required this.lines});
  final String idempotencyKey;
  final String batchId;
  final String recipeRevision;
  final String warehouseId;
  final String reservationId;
  final DateTime occurredAt;
  final List<FnbLotDispositionLine> lines;
}