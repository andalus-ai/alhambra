import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'sqlite_inventory_receiving_store.dart';

final class SqliteInventoryStockMovementStore
    implements InventoryStockMovementTransactionPort {
  SqliteInventoryStockMovementStore(this.database);

  final Database database;

  Future<void> initialize() =>
      SqliteInventoryReceivingStore(database).initialize();

  @override
  Future<InventoryStockMovement> recordMovement({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryStockMovementCommand command,
    required String payloadFingerprint,
    required String movementId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) =>
      database.transaction((tx) async {
        if (actorId != scope.principalId) {
          throw StateError('Movement actor is outside trusted execution scope.');
        }
        final scopeId = scope.persistenceScope;
        final prior = await tx.query('''
          SELECT fingerprint, movement_id FROM inventory_stock_movement_idempotency
          WHERE scope_id = :scope AND idempotency_key = :key
        ''', parameters: {'scope': scopeId, 'key': command.idempotencyKey});
        if (prior.isNotEmpty) {
          if (prior.single['fingerprint'] != payloadFingerprint) {
            throw const InventoryIdempotencyConflict();
          }
          final rows = await tx.query('''
            SELECT * FROM inventory_stock_movement
            WHERE scope_id = :scope AND movement_id = :movement
          ''', parameters: {
            'scope': scopeId,
            'movement': prior.single['movement_id'],
          });
          if (rows.isEmpty) {
            throw StateError('Committed stock movement idempotency result is missing.');
          }
          final lotRows = await tx.query('''
            SELECT warehouse_id FROM inventory_lot
            WHERE scope_id = :scope AND lot_id = :lot
          ''', parameters: {
            'scope': scopeId,
            'lot': rows.single['lot_id'],
          });
          if (lotRows.isEmpty ||
              !scope.warehouseIds.contains(lotRows.single['warehouse_id'])) {
            throw StateError('Movement is outside the trusted warehouse scope.');
          }
          return _movement(rows.single);
        }

        final lots = await tx.query('''
          SELECT * FROM inventory_lot
          WHERE scope_id = :scope AND lot_id = :lot
        ''', parameters: {'scope': scopeId, 'lot': command.lotId});
        if (lots.isEmpty) throw const InventoryStockMovementConflict();
        final lot = lots.single;
        if (!scope.warehouseIds.contains(lot['warehouse_id'])) {
          throw StateError('Lot is outside the trusted warehouse scope.');
        }
        final status = InventoryLotStatus.values.byName(lot['status'] as String);
        final onHand = lot['quantity_coefficient'] as int;
        final reserved = lot['reserved_coefficient'] as int;
        final scale = lot['quantity_scale'] as int;
        if (lot['revision'] != command.expectedRevision ||
            scale != command.quantity.scale ||
            status == InventoryLotStatus.depleted ||
            status == InventoryLotStatus.disposed) {
          throw const InventoryStockMovementConflict();
        }

        final isIncrease =
            command.type == InventoryStockMovementType.adjustmentIncrease;
        final before = InventoryQuantity(coefficient: onHand, scale: scale);
        final requested = command.quantity;
        int nextOnHand;
        if (isIncrease) {
          if (status == InventoryLotStatus.recalled) {
            throw const InventoryStockMovementConflict();
          }
          nextOnHand = onHand + requested.coefficient;
        } else {
          if (requested.coefficient > onHand - reserved) {
            throw const InventoryStockMovementConflict();
          }
          if (command.type == InventoryStockMovementType.issue &&
              status != InventoryLotStatus.released) {
            throw const InventoryStockMovementConflict();
          }
          nextOnHand = onHand - requested.coefficient;
        }

        var nextStatus = status;
        if (nextOnHand == 0) {
          if (reserved != 0) throw const InventoryStockMovementConflict();
          nextStatus = command.type == InventoryStockMovementType.disposal
              ? InventoryLotStatus.disposed
              : InventoryLotStatus.depleted;
        }
        final nextRevision = command.expectedRevision + 1;
        final occurred = command.occurredAt.toUtc().toIso8601String();
        final recorded = recordedAt.toUtc().toIso8601String();
        await tx.execute('''
          UPDATE inventory_lot
          SET quantity_coefficient = :quantity, status = :status,
              revision = revision + 1
          WHERE scope_id = :scope AND lot_id = :lot AND revision = :revision
        ''', parameters: {
          'quantity': nextOnHand,
          'status': nextStatus.name,
          'scope': scopeId,
          'lot': command.lotId,
          'revision': command.expectedRevision,
        });
        final confirmed = await tx.query('''
          SELECT revision, quantity_coefficient FROM inventory_lot
          WHERE scope_id = :scope AND lot_id = :lot
        ''', parameters: {'scope': scopeId, 'lot': command.lotId});
        if (confirmed.isEmpty ||
            confirmed.single['revision'] != nextRevision ||
            confirmed.single['quantity_coefficient'] != nextOnHand) {
          throw const InventoryStockMovementConflict();
        }

        await tx.execute('''
          INSERT INTO inventory_stock_movement
            (scope_id, movement_id, lot_id, movement_type,
             quantity_coefficient, quantity_scale, before_coefficient,
             after_coefficient, reason_code, source_reference,
             occurred_at, recorded_at, lot_revision)
          VALUES (:scope, :movement, :lot, :type, :quantity, :scale,
                  :before, :after, :reason, :source, :occurred, :recorded,
                  :revision)
        ''', parameters: {
          'scope': scopeId,
          'movement': movementId,
          'lot': command.lotId,
          'type': command.type.name,
          'quantity': requested.coefficient,
          'scale': scale,
          'before': onHand,
          'after': nextOnHand,
          'reason': command.reasonCode,
          'source': command.sourceReference,
          'occurred': occurred,
          'recorded': recorded,
          'revision': nextRevision,
        });
        await tx.execute('''
          INSERT INTO inventory_stock_movement_idempotency
            (scope_id, idempotency_key, fingerprint, movement_id, created_at)
          VALUES (:scope, :key, :fingerprint, :movement, :created)
        ''', parameters: {
          'scope': scopeId,
          'key': command.idempotencyKey,
          'fingerprint': payloadFingerprint,
          'movement': movementId,
          'created': recorded,
        });
        await tx.execute('''
          INSERT INTO inventory_audit
            (audit_id, scope_id, actor_id, action, resource_type, resource_id,
             aggregate_revision, occurred_at, metadata_json)
          VALUES (:audit, :scope, :actor, 'inventory.stock.moved',
                  'inventory_lot', :lot, :revision, :recorded, :metadata)
        ''', parameters: {
          'audit': auditId,
          'scope': scopeId,
          'actor': actorId,
          'lot': command.lotId,
          'revision': nextRevision,
          'recorded': recorded,
          'metadata': jsonEncode({
            'movementId': movementId,
            'type': command.type.name,
            'quantityCoefficient': requested.coefficient,
            'quantityScale': scale,
            'beforeCoefficient': onHand,
            'afterCoefficient': nextOnHand,
            'reasonCode': command.reasonCode,
            'sourceReference': command.sourceReference,
          }),
        });
        await tx.execute('''
          INSERT INTO inventory_outbox
            (event_id, scope_id, aggregate_type, aggregate_id,
             aggregate_revision, event_type, schema_version, occurred_at,
             payload_json)
          VALUES (:event, :scope, 'inventory_lot', :lot, :revision,
                  'inventory.stock.moved', 1, :recorded, :payload)
        ''', parameters: {
          'event': eventId,
          'scope': scopeId,
          'lot': command.lotId,
          'revision': nextRevision,
          'recorded': recorded,
          'payload': jsonEncode({
            'movementId': movementId,
            'lotId': command.lotId,
            'type': command.type.name,
            'quantityCoefficient': requested.coefficient,
            'quantityScale': scale,
            'beforeCoefficient': onHand,
            'afterCoefficient': nextOnHand,
            'reasonCode': command.reasonCode,
            'sourceReference': command.sourceReference,
            'occurredAt': occurred,
          }),
        });
        return InventoryStockMovement(
          id: movementId,
          lotId: command.lotId,
          type: command.type,
          quantity: requested,
          beforeQuantity: before,
          afterQuantity: InventoryQuantity(coefficient: nextOnHand, scale: scale),
          reasonCode: command.reasonCode,
          sourceReference: command.sourceReference,
          occurredAt: command.occurredAt.toUtc(),
          recordedAt: recordedAt.toUtc(),
          lotRevision: nextRevision,
        );
      });

  InventoryStockMovement _movement(Map<String, Object?> row) {
    final scale = row['quantity_scale'] as int;
    return InventoryStockMovement(
      id: row['movement_id'] as String,
      lotId: row['lot_id'] as String,
      type: InventoryStockMovementType.values.byName(row['movement_type'] as String),
      quantity: InventoryQuantity(coefficient: row['quantity_coefficient'] as int, scale: scale),
      beforeQuantity: InventoryQuantity(coefficient: row['before_coefficient'] as int, scale: scale),
      afterQuantity: InventoryQuantity(coefficient: row['after_coefficient'] as int, scale: scale),
      reasonCode: row['reason_code'] as String,
      sourceReference: row['source_reference'] as String,
      occurredAt: DateTime.parse(row['occurred_at'] as String),
      recordedAt: DateTime.parse(row['recorded_at'] as String),
      lotRevision: row['lot_revision'] as int,
    );
  }
}
