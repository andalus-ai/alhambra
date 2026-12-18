import '../models/fnb_production_batch_plan.dart';

enum FnbInventoryOperationStatus { accepted, rejected }

class FnbInventoryOperationResult {
  const FnbInventoryOperationResult({
    required this.status,
    this.operationId,
    this.message,
  });

  final FnbInventoryOperationStatus status;
  final String? operationId;
  final String? message;

  bool get accepted => status == FnbInventoryOperationStatus.accepted;
}

class FnbInventoryReservationCommand {
  const FnbInventoryReservationCommand({
    required this.idempotencyKey,
    required this.batchId,
    required this.warehouseId,
    required this.demands,
  });

  final String idempotencyKey;
  final String batchId;
  final String warehouseId;
  final List<FnbProductionIngredientDemand> demands;
}

class FnbInventoryDispositionLine {
  const FnbInventoryDispositionLine({
    required this.productId,
    required this.usedQuantity,
    required this.wastedQuantity,
    required this.unit,
  });

  final String productId;
  final double usedQuantity;
  final double wastedQuantity;
  final String unit;
}

class FnbInventoryDispositionCommand {
  const FnbInventoryDispositionCommand({
    required this.idempotencyKey,
    required this.reservationId,
    required this.warehouseId,
    required this.lines,
  });

  final String idempotencyKey;
  final String reservationId;
  final String warehouseId;
  final List<FnbInventoryDispositionLine> lines;
}

class FnbInventoryReservationReleaseCommand {
  const FnbInventoryReservationReleaseCommand({
    required this.idempotencyKey,
    required this.reservationId,
    required this.reason,
  });

  final String idempotencyKey;
  final String reservationId;
  final String reason;
}

/// Host-injected boundary to the canonical Commerce Inventory capability.
///
/// Implementations must authorize trusted tenant/workspace/warehouse scope,
/// atomically deduplicate idempotency keys, reject same-key/different-payload
/// replays, and commit stock changes with an outbox record in one transaction.
abstract interface class FnbProductionInventoryPort {
  Future<FnbInventoryOperationResult> reserve(
    FnbInventoryReservationCommand command,
  );

  Future<FnbInventoryOperationResult> commitDisposition(
    FnbInventoryDispositionCommand command,
  );

  Future<FnbInventoryOperationResult> release(
    FnbInventoryReservationReleaseCommand command,
  );
}
