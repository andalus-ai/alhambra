import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';

abstract interface class InventoryReservationAuthorizationPort {
  Future<bool> canReserve({
    required InventoryExecutionScope scope,
    required String productId,
    required String warehouseId,
  });

  Future<bool> canRelease({
    required InventoryExecutionScope scope,
    required String reservationId,
  });
}

abstract interface class InventoryReservationTransactionPort {
  Future<InventoryLotReservation> reserve({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReservationCommand command,
    required String payloadFingerprint,
    required String reservationId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  });

  Future<InventoryLotReservation> release({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReservationReleaseCommand command,
    required String payloadFingerprint,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  });
}

final class InventoryReservationIdempotencyConflict implements Exception {
  const InventoryReservationIdempotencyConflict();

  @override
  String toString() => 'Inventory reservation idempotency key conflicts with prior request.';
}

final class InventoryInsufficientStock implements Exception {
  const InventoryInsufficientStock();

  @override
  String toString() => 'Insufficient eligible Inventory stock for reservation.';
}

final class InventoryReservationNotFound implements Exception {
  const InventoryReservationNotFound();

  @override
  String toString() => 'Inventory reservation was not found in this scope.';
}

final class InventoryReservationStateConflict implements Exception {
  const InventoryReservationStateConflict();

  @override
  String toString() => 'Inventory reservation is not in a releasable state.';
}
