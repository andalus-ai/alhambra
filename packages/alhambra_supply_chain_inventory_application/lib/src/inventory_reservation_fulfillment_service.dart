import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';
import 'inventory_reservation_fulfillment_port.dart';

/// Authorizes and fingerprints allocation-aware reservation fulfillment.
final class InventoryReservationFulfillmentService {
  InventoryReservationFulfillmentService({
    required InventoryReservationFulfillmentAuthorizationPort authorization,
    required InventoryReservationFulfillmentTransactionPort transactions,
    required InventoryIdGenerator ids,
    DateTime Function()? clock,
  })  : _authorization = authorization,
        _transactions = transactions,
        _ids = ids,
        _clock = clock ?? DateTime.now;

  final InventoryReservationFulfillmentAuthorizationPort _authorization;
  final InventoryReservationFulfillmentTransactionPort _transactions;
  final InventoryIdGenerator _ids;
  final DateTime Function() _clock;

  Future<InventoryLotReservationFulfillment> fulfill({
    required InventoryExecutionScope scope,
    required InventoryLotReservationFulfillmentCommand command,
  }) async {
    if (!await _authorization.canFulfill(
      scope: scope,
      reservationId: command.reservationId,
    )) {
      throw StateError('Reservation fulfillment is not authorized.');
    }
    return _transactions.fulfill(
      scope: scope,
      actorId: scope.principalId,
      command: command,
      payloadFingerprint: _fingerprint(command),
      fulfillmentId: _ids.nextId('inventory-reservation-fulfillment'),
      auditId: _ids.nextId('inventory-audit'),
      eventId: _ids.nextId('inventory-event'),
      recordedAt: _clock().toUtc(),
    );
  }

  static String _fingerprint(InventoryLotReservationFulfillmentCommand c) {
    final fields = <String>[
      'inventory.reservation.fulfillment.v1',
      c.reservationId,
      c.quantity.coefficient.toString(),
      c.quantity.scale.toString(),
      c.occurredAt.toUtc().microsecondsSinceEpoch.toString(),
      c.reasonCode,
      c.sourceReference,
    ];
    final canonical = fields.map((v) => '${v.length}:$v').join('|');
    return 'sha256:v1:${sha256.convert(utf8.encode(canonical))}';
  }
}
