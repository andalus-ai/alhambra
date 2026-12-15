import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';

/// Host authorization boundary for lot lifecycle decisions.
abstract interface class InventoryLifecycleAuthorizationPort {
  Future<bool> canChangeLotStatus({
    required InventoryExecutionScope scope,
    required String lotId,
    required InventoryLotStatus targetStatus,
    required String reasonCode,
    String? evidenceReference,
  });
}

/// Atomic lifecycle persistence boundary. Implementations commit the lot
/// revision, idempotency result, audit record and outbox event together.
abstract interface class InventoryLifecycleTransactionPort {
  Future<InventoryLotSnapshot> changeStatus({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotStatusChangeCommand command,
    required String payloadFingerprint,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  });
}

/// A stale lot revision or an illegal transition was requested.
final class InventoryLotLifecycleConflict implements Exception {
  const InventoryLotLifecycleConflict();

  @override
  String toString() => 'Inventory lot lifecycle state conflicts with request.';
}
