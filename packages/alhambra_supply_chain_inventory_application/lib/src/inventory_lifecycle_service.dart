import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'inventory_lifecycle_port.dart';
import 'inventory_receiving_port.dart';

/// Coordinates trusted host authorization and atomic lot lifecycle changes.
final class InventoryLotLifecycleService {
  InventoryLotLifecycleService({
    required InventoryLifecycleAuthorizationPort authorization,
    required InventoryLifecycleTransactionPort transactions,
    required InventoryIdGenerator ids,
    DateTime Function()? clock,
  })  : _authorization = authorization,
        _transactions = transactions,
        _ids = ids,
        _clock = clock ?? DateTime.now;

  final InventoryLifecycleAuthorizationPort _authorization;
  final InventoryLifecycleTransactionPort _transactions;
  final InventoryIdGenerator _ids;
  final DateTime Function() _clock;

  Future<InventoryLotSnapshot> changeStatus({
    required InventoryExecutionScope scope,
    required InventoryLotStatusChangeCommand command,
  }) async {
    final reason = command.reasonCode;
    if (reason == null || reason.trim().isEmpty) {
      throw ArgumentError('A lifecycle reason code is required.');
    }
    if (command.targetStatus == InventoryLotStatus.released &&
        (command.sourceReference == null ||
            command.sourceReference!.trim().isEmpty)) {
      throw ArgumentError('Quality release requires an evidence reference.');
    }
    if (command.targetStatus == InventoryLotStatus.recalled &&
        (command.sourceReference == null ||
            command.sourceReference!.trim().isEmpty)) {
      throw ArgumentError('Recall requires a traceable case reference.');
    }
    if (!await _authorization.canChangeLotStatus(
      scope: scope,
      lotId: command.lotId,
      targetStatus: command.targetStatus,
      reasonCode: reason,
      evidenceReference: command.sourceReference,
    )) {
      throw StateError('Inventory lot lifecycle change is not authorized.');
    }
    return _transactions.changeStatus(
      scope: scope,
      actorId: scope.principalId,
      command: command,
      payloadFingerprint: _fingerprint(command),
      auditId: _ids.nextId('inventory-audit'),
      eventId: _ids.nextId('inventory-event'),
      recordedAt: _clock().toUtc(),
    );
  }

  static String _fingerprint(InventoryLotStatusChangeCommand c) {
    final fields = <String>[
      'inventory.lot.status.v1',
      c.lotId,
      c.expectedRevision.toString(),
      c.targetStatus.name,
      c.occurredAt.toUtc().microsecondsSinceEpoch.toString(),
      c.reasonCode ?? '',
      c.sourceReference ?? '',
    ];
    final canonical = fields.map((v) => '${v.length}:$v').join('|');
    return 'sha256:v1:${sha256.convert(utf8.encode(canonical))}';
  }
}
