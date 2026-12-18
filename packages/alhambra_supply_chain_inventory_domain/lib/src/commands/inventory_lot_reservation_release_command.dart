/// Idempotent request to release the unconsumed balance of a reservation.
final class InventoryLotReservationReleaseCommand {
  InventoryLotReservationReleaseCommand({
    required this.idempotencyKey,
    required this.reservationId,
    required this.occurredAt,
    this.reasonCode,
  }) {
    if (idempotencyKey.trim().isEmpty) {
      throw ArgumentError.value(
        idempotencyKey,
        'idempotencyKey',
        'Must not be empty.',
      );
    }
    if (reservationId.trim().isEmpty) {
      throw ArgumentError.value(
        reservationId,
        'reservationId',
        'Must not be empty.',
      );
    }
    if (reasonCode != null && reasonCode!.trim().isEmpty) {
      throw ArgumentError.value(
        reasonCode,
        'reasonCode',
        'Must not be empty.',
      );
    }
  }

  final String idempotencyKey;
  final String reservationId;
  final DateTime occurredAt;
  final String? reasonCode;
}
