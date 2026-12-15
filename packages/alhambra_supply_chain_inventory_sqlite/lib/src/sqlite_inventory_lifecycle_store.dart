import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'sqlite_inventory_receiving_store.dart';

/// Transactional lot lifecycle adapter sharing the host Inventory database.
final class SqliteInventoryLifecycleStore
    implements InventoryLifecycleTransactionPort {
  SqliteInventoryLifecycleStore(this.database);

  final Database database;

  Future<void> initialize() =>
      SqliteInventoryReceivingStore(database).initialize();

  @override
  Future<InventoryLotSnapshot> changeStatus({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotStatusChangeCommand command,
    required String payloadFingerprint,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) =>
      database.transaction((tx) async {
        if (actorId != scope.principalId) {
          throw StateError('Lifecycle actor is outside trusted execution scope.');
        }
        final scopeId = scope.persistenceScope;
        final prior = await tx.query('''
          SELECT fingerprint, lot_id FROM inventory_idempotency
          WHERE scope_id = :scope AND operation = 'lot-status'
            AND idempotency_key = :key
        ''', parameters: {
          'scope': scopeId,
          'key': command.idempotencyKey,
        });
        if (prior.isNotEmpty) {
          if (prior.single['fingerprint'] != payloadFingerprint) {
            throw const InventoryIdempotencyConflict();
          }
          final replay = await _findLot(
            tx,
            scopeId,
            prior.single['lot_id'] as String,
          );
          if (replay == null) {
            throw StateError('Committed lifecycle idempotency result is missing.');
          }
          if (!scope.warehouseIds.contains(replay['warehouse_id'])) {
            throw StateError('Lot is outside the trusted execution scope.');
          }
          return _snapshot(replay);
        }

        final rows = await tx.query('''
          SELECT * FROM inventory_lot
          WHERE scope_id = :scope AND lot_id = :lot
        ''', parameters: {'scope': scopeId, 'lot': command.lotId});
        if (rows.isEmpty) throw const InventoryLotLifecycleConflict();
        final lot = rows.single;
        if (!scope.warehouseIds.contains(lot['warehouse_id']) ||
            actorId != scope.principalId) {
          throw StateError('Lot is outside the trusted execution scope.');
        }
        final current = InventoryLotStatus.values.byName(lot['status'] as String);
        final target = command.targetStatus;
        if (lot['revision'] != command.expectedRevision ||
            !_allowed(current, target)) {
          throw const InventoryLotLifecycleConflict();
        }
        final reason = command.reasonCode;
        if (reason == null || reason.trim().isEmpty) {
          throw ArgumentError('A lifecycle reason code is required.');
        }
        if (target == InventoryLotStatus.released) {
          final evidence = command.sourceReference;
          if (evidence == null || evidence.trim().isEmpty) {
            throw ArgumentError('Quality release requires an evidence reference.');
          }
          final expiry = lot['expiry_at'] as String?;
          if (expiry != null &&
              !DateTime.parse(expiry).isAfter(command.occurredAt.toUtc())) {
            throw const InventoryLotLifecycleConflict();
          }
        }
        if (target == InventoryLotStatus.recalled &&
            (command.sourceReference == null ||
                command.sourceReference!.trim().isEmpty)) {
          throw ArgumentError('Recall requires a traceable case reference.');
        }

        final nextRevision = command.expectedRevision + 1;
        final occurredAt = command.occurredAt.toUtc().toIso8601String();
        final recorded = recordedAt.toUtc().toIso8601String();
        await tx.execute('''
          UPDATE inventory_lot
          SET status = :status, revision = revision + 1
          WHERE scope_id = :scope AND lot_id = :lot
            AND revision = :revision AND status = :current
        ''', parameters: {
          'status': target.name,
          'scope': scopeId,
          'lot': command.lotId,
          'revision': command.expectedRevision,
          'current': current.name,
        });
        final confirmed = await _findLot(tx, scopeId, command.lotId);
        if (confirmed == null ||
            confirmed['revision'] != nextRevision ||
            confirmed['status'] != target.name) {
          throw const InventoryLotLifecycleConflict();
        }

        await tx.execute('''
          INSERT INTO inventory_idempotency
            (scope_id, operation, idempotency_key, fingerprint, lot_id, created_at)
          VALUES (:scope, 'lot-status', :key, :fingerprint, :lot, :created)
        ''', parameters: {
          'scope': scopeId,
          'key': command.idempotencyKey,
          'fingerprint': payloadFingerprint,
          'lot': command.lotId,
          'created': recorded,
        });
        final metadata = <String, Object?>{
          'fromStatus': current.name,
          'toStatus': target.name,
          'reasonCode': reason,
          if (command.sourceReference != null)
            'evidenceReference': command.sourceReference,
        };
        await tx.execute('''
          INSERT INTO inventory_audit
            (audit_id, scope_id, actor_id, action, resource_type, resource_id,
             aggregate_revision, occurred_at, metadata_json)
          VALUES (:audit, :scope, :actor, 'inventory.lot.status_changed',
                  'inventory_lot', :lot, :revision, :occurred, :metadata)
        ''', parameters: {
          'audit': auditId,
          'scope': scopeId,
          'actor': actorId,
          'lot': command.lotId,
          'revision': nextRevision,
          'occurred': recorded,
          'metadata': jsonEncode(metadata),
        });
        await tx.execute('''
          INSERT INTO inventory_outbox
            (event_id, scope_id, aggregate_type, aggregate_id,
             aggregate_revision, event_type, schema_version, occurred_at,
             payload_json)
          VALUES (:event, :scope, 'inventory_lot', :lot, :revision,
                  'inventory.lot.status_changed', 1, :occurred, :payload)
        ''', parameters: {
          'event': eventId,
          'scope': scopeId,
          'lot': command.lotId,
          'revision': nextRevision,
          'occurred': recorded,
          'payload': jsonEncode({
            'lotId': command.lotId,
            'fromStatus': current.name,
            'toStatus': target.name,
            'reasonCode': reason,
            'occurredAt': occurredAt,
            if (command.sourceReference != null)
              'evidenceReference': command.sourceReference,
          }),
        });
        return _snapshot(confirmed);
      });

  static bool _allowed(InventoryLotStatus from, InventoryLotStatus to) {
    switch (from) {
      case InventoryLotStatus.received:
        return to == InventoryLotStatus.quarantined ||
            to == InventoryLotStatus.released ||
            to == InventoryLotStatus.recalled;
      case InventoryLotStatus.quarantined:
        return to == InventoryLotStatus.released ||
            to == InventoryLotStatus.recalled;
      case InventoryLotStatus.released:
        return to == InventoryLotStatus.quarantined ||
            to == InventoryLotStatus.recalled;
      case InventoryLotStatus.recalled:
      case InventoryLotStatus.depleted:
      case InventoryLotStatus.disposed:
        return false;
    }
  }

  Future<Map<String, Object?>?> _findLot(
    DatabaseTransaction tx,
    String scopeId,
    String lotId,
  ) async {
    final rows = await tx.query('''
      SELECT * FROM inventory_lot WHERE scope_id = :scope AND lot_id = :lot
    ''', parameters: {'scope': scopeId, 'lot': lotId});
    return rows.isEmpty ? null : rows.single;
  }

  InventoryLotSnapshot _snapshot(Map<String, Object?> row) =>
      InventoryLotSnapshot(
        id: row['lot_id'] as String,
        productId: row['product_id'] as String,
        warehouseId: row['warehouse_id'] as String,
        lotCode: row['lot_code'] as String,
        unitCode: row['unit_code'] as String,
        onHandQuantity: InventoryQuantity(
          coefficient: row['quantity_coefficient'] as int,
          scale: row['quantity_scale'] as int,
        ),
        reservedQuantity: InventoryQuantity(
          coefficient: row['reserved_coefficient'] as int,
          scale: row['quantity_scale'] as int,
        ),
        receivedAt: DateTime.parse(row['received_at'] as String),
        expiryAt: row['expiry_at'] == null
            ? null
            : DateTime.parse(row['expiry_at'] as String),
        bestBeforeAt: row['best_before_at'] == null
            ? null
            : DateTime.parse(row['best_before_at'] as String),
        status: InventoryLotStatus.values.byName(row['status'] as String),
        revision: row['revision'] as int,
        supplierId: row['supplier_id'] as String?,
        supplierReference: row['supplier_reference'] as String?,
      );
}
