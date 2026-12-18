import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';
import 'inventory_reservation_port.dart';

/// Coordinates trusted scope, action authorization and atomic reservation work.
final class InventoryReservationService {
  InventoryReservationService({
    required InventoryReservationAuthorizationPort authorization,
    required InventoryReservationTransactionPort transactions,
    required InventoryIdGenerator ids,
    DateTime Function()? clock,
  })  : _authorization = authorization,
        _transactions = transactions,
        _ids = ids,
        _clock = clock ?? DateTime.now;

  final InventoryReservationAuthorizationPort _authorization;
  final InventoryReservationTransactionPort _transactions;
  final InventoryIdGenerator _ids;
  final DateTime Function() _clock;

  Future<InventoryLotReservation> reserve({
    required InventoryExecutionScope scope,
    required InventoryLotReservationCommand command,
  }) async {
    if (!scope.warehouseIds.contains(command.warehouseId)) {
      throw StateError('Warehouse is outside the trusted execution scope.');
    }
    if (!await _authorization.canReserve(
      scope: scope,
      productId: command.productId,
      warehouseId: command.warehouseId,
    )) {
      throw StateError('Inventory reservation is not authorized.');
    }
    return _transactions.reserve(
      scope: scope,
      actorId: scope.principalId,
      command: command,
      payloadFingerprint: _reserveFingerprint(command),
      reservationId: _ids.nextId('inventory-reservation'),
      auditId: _ids.nextId('inventory-audit'),
      eventId: _ids.nextId('inventory-event'),
      recordedAt: _clock().toUtc(),
    );
  }

  Future<InventoryLotReservation> release({
    required InventoryExecutionScope scope,
    required InventoryLotReservationReleaseCommand command,
  }) async {
    if (!await _authorization.canRelease(
      scope: scope,
      reservationId: command.reservationId,
    )) {
      throw StateError('Inventory reservation release is not authorized.');
    }
    return _transactions.release(
      scope: scope,
      actorId: scope.principalId,
      command: command,
      payloadFingerprint: _releaseFingerprint(command),
      auditId: _ids.nextId('inventory-audit'),
      eventId: _ids.nextId('inventory-event'),
      recordedAt: _clock().toUtc(),
    );
  }

  static String _reserveFingerprint(InventoryLotReservationCommand c) {
    final fields = <String>[
      'inventory.reservation.v1',
      c.productId,
      c.warehouseId,
      c.unitCode,
      c.quantity.coefficient.toString(),
      c.quantity.scale.toString(),
      c.requestedAt.toUtc().microsecondsSinceEpoch.toString(),
      c.policy.code,
    ];
    final canonical = fields.map((v) => '${v.length}:$v').join('|');
    return 'sha256:v1:${sha256.convert(utf8.encode(canonical))}';
  }

  static String _releaseFingerprint(InventoryLotReservationReleaseCommand c) {
    final fields = <String>[
      'inventory.reservation.release.v1',
      c.reservationId,
      c.occurredAt.toUtc().microsecondsSinceEpoch.toString(),
      c.reasonCode ?? '',
    ];
    final canonical = fields.map((v) => '${v.length}:$v').join('|');
    return 'sha256:v1:${sha256.convert(utf8.encode(canonical))}';
  }
}
