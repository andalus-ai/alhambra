import '../models/fnb_ingredient_lot.dart';

class FnbLotReservationCommand {
  const FnbLotReservationCommand({required this.idempotencyKey, required this.batchId, required this.recipeRevision, required this.productId, required this.warehouseId, required this.quantity, required this.unit, required this.asOf});
  final String idempotencyKey;
  final String batchId;
  final String recipeRevision;
  final String productId;
  final String warehouseId;
  final double quantity;
  final String unit;
  final DateTime asOf;
}

class FnbLotReservationResult {
  const FnbLotReservationResult({required this.reservationId, required this.allocations});
  final String reservationId;
  final List<FnbLotAllocation> allocations;
}

/// Optional extension to the canonical Commerce Inventory adapter.
/// Implementations must reserve lots atomically with the stock ledger and
/// persist batch/recipe/lot genealogy in the same transaction/outbox boundary.
abstract interface class FnbProductionLotTraceabilityPort {
  Future<List<FnbIngredientLot>> listEligibleLots({required String productId, required String warehouseId, required String unit, required DateTime asOf});
  Future<FnbLotReservationResult> reserveLots(FnbLotReservationCommand command);
  Future<void> recordDisposition(FnbProductionLotDisposition disposition);
}