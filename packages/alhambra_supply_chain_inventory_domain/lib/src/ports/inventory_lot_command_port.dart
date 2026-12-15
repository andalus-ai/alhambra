import '../commands/inventory_lot_receipt_command.dart';
import '../commands/inventory_lot_reservation_command.dart';
import '../commands/inventory_lot_reservation_release_command.dart';
import '../commands/inventory_lot_status_change_command.dart';
import '../models/inventory_lot_reservation.dart';
import '../models/inventory_lot_snapshot.dart';

/// Inventory-owned mutation boundary for lot receiving and reservations.
///
/// Implementations must resolve trusted scope, authorize every command,
/// persist idempotency outcomes, enforce optimistic concurrency, and commit
/// stock effects, lot state, audit and outbox records atomically. An in-memory
/// implementation or this interface alone does not provide those guarantees.
abstract interface class InventoryLotCommandPort {
  /// Creates a lot from an authorized receipt, or returns the original result
  /// for an identical idempotent replay.
  Future<InventoryLotSnapshot> receiveLot(InventoryLotReceiptCommand command);

  /// Applies an authorized lifecycle transition if [expectedRevision] matches.
  Future<InventoryLotSnapshot> changeLotStatus(
    InventoryLotStatusChangeCommand command,
  );

  /// Revalidates eligibility and commits all allocations atomically.
  ///
  /// Insufficient stock, a recall/quarantine race, or stale state must fail
  /// without returning a partial reservation.
  Future<InventoryLotReservation> reserveLots(
    InventoryLotReservationCommand command,
  );

  /// Releases only the still-unconsumed reservation balance.
  Future<InventoryLotReservation> releaseReservation(
    InventoryLotReservationReleaseCommand command,
  );
}
