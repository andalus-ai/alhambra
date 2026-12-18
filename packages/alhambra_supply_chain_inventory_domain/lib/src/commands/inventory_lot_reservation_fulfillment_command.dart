import '../models/inventory_quantity.dart';

/// Fulfils an exact quantity from an existing reservation.
final class InventoryLotReservationFulfillmentCommand {
  InventoryLotReservationFulfillmentCommand({
    required this.idempotencyKey,
    required this.reservationId,
    required this.quantity,
    required this.occurredAt,
    required this.reasonCode,
    required this.sourceReference,
  }) {
    for (final entry in {
      'idempotencyKey': idempotencyKey,
      'reservationId': reservationId,
      'reasonCode': reasonCode,
      'sourceReference': sourceReference,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        throw ArgumentError.value(entry.value, entry.key, 'Must not be empty.');
      }
    }
    if (quantity.isZero) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
  }

  final String idempotencyKey;
  final String reservationId;
  final InventoryQuantity quantity;
  final DateTime occurredAt;
  final String reasonCode;
  final String sourceReference;
}
