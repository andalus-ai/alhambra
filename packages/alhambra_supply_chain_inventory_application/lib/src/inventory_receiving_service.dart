import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_receiving_port.dart';

/// Coordinates trusted scope, authorization and the atomic receiving port.
///
/// This service does not own identity, persistence or event delivery. Its
/// dependencies are supplied by the host composition root.
final class InventoryReceivingService {
  InventoryReceivingService({
    required InventoryAuthorizationPort authorization,
    required InventoryReceivingTransactionPort transactions,
    required InventoryIdGenerator ids,
    DateTime Function()? clock,
  })  : _authorization = authorization,
        _transactions = transactions,
        _ids = ids,
        _clock = clock ?? DateTime.now;

  final InventoryAuthorizationPort _authorization;
  final InventoryReceivingTransactionPort _transactions;
  final InventoryIdGenerator _ids;
  final DateTime Function() _clock;

  Future<InventoryLotSnapshot> receive({
    required InventoryExecutionScope scope,
    required InventoryLotReceiptCommand command,
  }) async {
    if (!scope.warehouseIds.contains(command.warehouseId)) {
      throw StateError('Warehouse is outside the trusted execution scope.');
    }
    final allowed = await _authorization.canReceive(
      scope: scope,
      productId: command.productId,
      warehouseId: command.warehouseId,
    );
    if (!allowed) throw StateError('Inventory receipt is not authorized.');

    final recordedAt = _clock().toUtc();
    return _transactions.receive(
      scope: scope,
      actorId: scope.principalId,
      command: command,
      payloadFingerprint: _fingerprint(command),
      lotId: _ids.nextId('inventory-lot'),
      auditId: _ids.nextId('inventory-audit'),
      eventId: _ids.nextId('inventory-event'),
      recordedAt: recordedAt,
    );
  }

  /// Versioned, length-prefixed canonical representation of typed fields.
  /// It deliberately avoids arbitrary JSON map ordering and floating point.
  static String _fingerprint(InventoryLotReceiptCommand c) {
    final fields = <String>[
      'inventory.receipt.v1',
      c.receiptId,
      c.productId,
      c.warehouseId,
      c.lotCode,
      c.unitCode,
      c.quantity.coefficient.toString(),
      c.quantity.scale.toString(),
      c.receivedAt.toUtc().microsecondsSinceEpoch.toString(),
      c.expiryAt?.toUtc().microsecondsSinceEpoch.toString() ?? '',
      c.bestBeforeAt?.toUtc().microsecondsSinceEpoch.toString() ?? '',
      c.supplierId ?? '',
      c.supplierReference ?? '',
      c.source?.kind.name ?? '',
      c.source?.sourceId ?? '',
      c.source?.sourceLineId ?? '',
    ];
    final canonical = fields.map((v) => '${v.length}:$v').join('|');
    return 'sha256:v1:${sha256.convert(utf8.encode(canonical))}';
  }
}
