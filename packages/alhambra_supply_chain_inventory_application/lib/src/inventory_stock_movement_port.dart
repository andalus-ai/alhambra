import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';

abstract interface class InventoryStockMovementAuthorizationPort {
  Future<bool> canMoveStock({
    required InventoryExecutionScope scope,
    required String lotId,
    required InventoryStockMovementType type,
    required String reasonCode,
    required String sourceReference,
  });
}

abstract interface class InventoryStockMovementTransactionPort {
  Future<InventoryStockMovement> recordMovement({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryStockMovementCommand command,
    required String payloadFingerprint,
    required String movementId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  });
}

final class InventoryStockMovementConflict implements Exception {
  const InventoryStockMovementConflict();

  @override
  String toString() => 'Inventory stock movement conflicts with current lot state.';
}
