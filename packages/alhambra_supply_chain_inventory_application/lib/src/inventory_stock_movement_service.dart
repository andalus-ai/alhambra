import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';
import 'inventory_stock_movement_port.dart';

final class InventoryStockMovementService {
  InventoryStockMovementService({
    required InventoryStockMovementAuthorizationPort authorization,
    required InventoryStockMovementTransactionPort transactions,
    required InventoryIdGenerator ids,
    DateTime Function()? clock,
  })  : _authorization = authorization,
        _transactions = transactions,
        _ids = ids,
        _clock = clock ?? DateTime.now;

  final InventoryStockMovementAuthorizationPort _authorization;
  final InventoryStockMovementTransactionPort _transactions;
  final InventoryIdGenerator _ids;
  final DateTime Function() _clock;

  Future<InventoryStockMovement> record({
    required InventoryExecutionScope scope,
    required InventoryStockMovementCommand command,
  }) async {
    if (!await _authorization.canMoveStock(
      scope: scope,
      lotId: command.lotId,
      type: command.type,
      reasonCode: command.reasonCode,
      sourceReference: command.sourceReference,
    )) {
      throw StateError('Inventory stock movement is not authorized.');
    }
    return _transactions.recordMovement(
      scope: scope,
      actorId: scope.principalId,
      command: command,
      payloadFingerprint: _fingerprint(command),
      movementId: _ids.nextId('inventory-movement'),
      auditId: _ids.nextId('inventory-audit'),
      eventId: _ids.nextId('inventory-event'),
      recordedAt: _clock().toUtc(),
    );
  }

  static String _fingerprint(InventoryStockMovementCommand c) {
    final fields = <String>[
      'inventory.stock.movement.v1',
      c.lotId,
      c.expectedRevision.toString(),
      c.type.name,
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
