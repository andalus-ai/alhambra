import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';

abstract interface class InventoryReservationFulfillmentAuthorizationPort {
  Future<bool> canFulfill({
    required InventoryExecutionScope scope,
    required String reservationId,
  });
}

/// Implementations must consume only the reservation's remaining original
/// allocations and atomically write lot balances, movement history,
/// fulfillment/idempotency records, audit and outbox.
abstract interface class InventoryReservationFulfillmentTransactionPort {
  Future<InventoryLotReservationFulfillment> fulfill({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReservationFulfillmentCommand command,
    required String payloadFingerprint,
    required String fulfillmentId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  });
}

final class InventoryReservationFulfillmentConflict implements Exception {
  const InventoryReservationFulfillmentConflict();

  @override
  String toString() => 'Reservation fulfillment conflicts with current allocations or state.';
}
