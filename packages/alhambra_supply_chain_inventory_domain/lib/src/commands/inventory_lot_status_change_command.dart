import '../models/inventory_lot_status.dart';

/// Idempotent, revision-checked request to change a lot's operational status.
///
/// Legal transitions, authorization and evidence requirements are enforced by
/// the owning Inventory service, not by this transport-neutral command.
final class InventoryLotStatusChangeCommand {
  InventoryLotStatusChangeCommand({
    required this.idempotencyKey,
    required this.lotId,
    required this.expectedRevision,
    required this.targetStatus,
    required this.occurredAt,
    this.reasonCode,
    this.sourceReference,
  }) {
    _requireText(idempotencyKey, 'idempotencyKey');
    _requireText(lotId, 'lotId');
    if (expectedRevision < 0) {
      throw ArgumentError.value(
        expectedRevision,
        'expectedRevision',
        'Must be >= 0.',
      );
    }
    if (targetStatus == InventoryLotStatus.received) {
      throw ArgumentError.value(
        targetStatus,
        'targetStatus',
        'A lot cannot transition back to received.',
      );
    }
    if (reasonCode != null) _requireText(reasonCode!, 'reasonCode');
    if (sourceReference != null) {
      _requireText(sourceReference!, 'sourceReference');
    }
  }

  final String idempotencyKey;
  final String lotId;
  final int expectedRevision;
  final InventoryLotStatus targetStatus;
  final DateTime occurredAt;
  final String? reasonCode;
  final String? sourceReference;

  static void _requireText(String value, String field) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
  }
}
