import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

/// SQLite implementation of the first Inventory receiving transaction slice.
///
/// The host owns and opens [database], including path, encryption, backup and
/// lifecycle policy. This adapter never opens a connection or authenticates
/// callers. The host must pass a scope resolved from trusted identity context.
final class SqliteInventoryReceivingStore
    implements InventoryReceivingTransactionPort {
  SqliteInventoryReceivingStore(this.database);

  final Database database;
  static const schemaVersion = 5;

  Future<void> initialize() async {
    // Configure lock waiting on this connection; host still owns its lifecycle.
    await database.execute('PRAGMA busy_timeout = 5000');
    final rows = await database.query('PRAGMA user_version');
    final version = rows.isEmpty ? 0 : rows.first.values.first as int;
    if (version > schemaVersion) {
      throw UnsupportedError('Inventory schema is newer than this adapter.');
    }
    if (version == schemaVersion) return;
    await database.transaction((tx) async {
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_receipt (
          scope_id TEXT NOT NULL,
          receipt_id TEXT NOT NULL,
          lot_id TEXT NOT NULL,
          product_id TEXT NOT NULL,
          warehouse_id TEXT NOT NULL,
          source_supplier_id TEXT,
          source_reference TEXT,
          source_type TEXT,
          source_id TEXT,
          source_line_id TEXT,
          received_at TEXT NOT NULL,
          recorded_at TEXT NOT NULL,
          PRIMARY KEY (scope_id, receipt_id),
          UNIQUE (scope_id, lot_id)
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_lot (
          scope_id TEXT NOT NULL,
          lot_id TEXT NOT NULL,
          product_id TEXT NOT NULL,
          warehouse_id TEXT NOT NULL,
          lot_code TEXT NOT NULL,
          unit_code TEXT NOT NULL,
          quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
          quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
          reserved_coefficient INTEGER NOT NULL DEFAULT 0 CHECK (reserved_coefficient >= 0 AND reserved_coefficient <= quantity_coefficient),
          received_at TEXT NOT NULL,
          expiry_at TEXT,
          best_before_at TEXT,
          status TEXT NOT NULL CHECK (status IN ('received', 'quarantined', 'released', 'recalled', 'depleted', 'disposed')),
          revision INTEGER NOT NULL CHECK (revision >= 0),
          supplier_id TEXT,
          supplier_reference TEXT,
          PRIMARY KEY (scope_id, lot_id)
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_idempotency (
          scope_id TEXT NOT NULL,
          operation TEXT NOT NULL,
          idempotency_key TEXT NOT NULL,
          fingerprint TEXT NOT NULL,
          lot_id TEXT NOT NULL,
          created_at TEXT NOT NULL,
          PRIMARY KEY (scope_id, operation, idempotency_key)
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_audit (
          audit_id TEXT PRIMARY KEY,
          scope_id TEXT NOT NULL,
          actor_id TEXT NOT NULL,
          action TEXT NOT NULL,
          resource_type TEXT NOT NULL,
          resource_id TEXT NOT NULL,
          aggregate_revision INTEGER NOT NULL,
          occurred_at TEXT NOT NULL,
          metadata_json TEXT NOT NULL
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_outbox (
          event_id TEXT PRIMARY KEY,
          scope_id TEXT NOT NULL,
          aggregate_type TEXT NOT NULL,
          aggregate_id TEXT NOT NULL,
          aggregate_revision INTEGER NOT NULL,
          event_type TEXT NOT NULL,
          schema_version INTEGER NOT NULL,
          occurred_at TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          state TEXT NOT NULL DEFAULT 'pending'
            CHECK (state IN ('pending', 'leased', 'delivered', 'deadLetter'))
        )
      ''');
      if (version == 1) {
        await tx.execute('ALTER TABLE inventory_receipt ADD COLUMN source_type TEXT');
        await tx.execute('ALTER TABLE inventory_receipt ADD COLUMN source_id TEXT');
        await tx.execute('ALTER TABLE inventory_receipt ADD COLUMN source_line_id TEXT');
      }
      await tx.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS inventory_receipt_source_line
        ON inventory_receipt(scope_id, source_type, source_id, source_line_id)
        WHERE source_type IS NOT NULL
      ''');
      if (version > 0 && version < 3) {
        // M23 constrained lots to the initial received state and zero reserved
        // quantity. Rebuild the table transactionally to support reservation
        // balances and the complete lifecycle vocabulary without losing rows.
        await tx.execute('ALTER TABLE inventory_lot RENAME TO inventory_lot_legacy');
        await tx.execute('''
          CREATE TABLE inventory_lot (
            scope_id TEXT NOT NULL,
            lot_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            warehouse_id TEXT NOT NULL,
            lot_code TEXT NOT NULL,
            unit_code TEXT NOT NULL,
            quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
            quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
            reserved_coefficient INTEGER NOT NULL DEFAULT 0
              CHECK (reserved_coefficient >= 0 AND reserved_coefficient <= quantity_coefficient),
            received_at TEXT NOT NULL,
            expiry_at TEXT,
            best_before_at TEXT,
            status TEXT NOT NULL CHECK (status IN
              ('received', 'quarantined', 'released', 'recalled', 'depleted', 'disposed')),
            revision INTEGER NOT NULL CHECK (revision >= 0),
            supplier_id TEXT,
            supplier_reference TEXT,
            PRIMARY KEY (scope_id, lot_id)
          )
        ''');
        await tx.execute('''
          INSERT INTO inventory_lot
            (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
             quantity_coefficient, quantity_scale, reserved_coefficient,
             received_at, expiry_at, best_before_at, status, revision,
             supplier_id, supplier_reference)
          SELECT scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
                 quantity_coefficient, quantity_scale, reserved_coefficient,
                 received_at, expiry_at, best_before_at, status, revision,
                 supplier_id, supplier_reference
          FROM inventory_lot_legacy
        ''');
        await tx.execute('DROP TABLE inventory_lot_legacy');
      }
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_reservation (
          scope_id TEXT NOT NULL,
          reservation_id TEXT NOT NULL,
          idempotency_key TEXT NOT NULL,
          product_id TEXT NOT NULL,
          warehouse_id TEXT NOT NULL,
          unit_code TEXT NOT NULL,
          quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
          quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
          state TEXT NOT NULL CHECK (state IN ('active', 'released')),
          created_at TEXT NOT NULL,
          released_at TEXT,
          release_reason TEXT,
          PRIMARY KEY (scope_id, reservation_id)
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_reservation_allocation (
          scope_id TEXT NOT NULL,
          reservation_id TEXT NOT NULL,
          allocation_index INTEGER NOT NULL CHECK (allocation_index >= 0),
          lot_id TEXT NOT NULL,
          quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
          quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
          lot_revision INTEGER NOT NULL CHECK (lot_revision >= 0),
          expiry_at TEXT,
          PRIMARY KEY (scope_id, reservation_id, lot_id)
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_reservation_idempotency (
          scope_id TEXT NOT NULL,
          operation TEXT NOT NULL,
          idempotency_key TEXT NOT NULL,
          fingerprint TEXT NOT NULL,
          reservation_id TEXT NOT NULL,
          created_at TEXT NOT NULL,
          PRIMARY KEY (scope_id, operation, idempotency_key)
        )
      ''');
      if (version < 4) {
        // Allow a physically depleted lot while preserving the reservation bound.
        await tx.execute('ALTER TABLE inventory_lot RENAME TO inventory_lot_v3');
        await tx.execute('''
          CREATE TABLE inventory_lot (
            scope_id TEXT NOT NULL, lot_id TEXT NOT NULL, product_id TEXT NOT NULL,
            warehouse_id TEXT NOT NULL, lot_code TEXT NOT NULL, unit_code TEXT NOT NULL,
            quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient >= 0),
            quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
            reserved_coefficient INTEGER NOT NULL DEFAULT 0
              CHECK (reserved_coefficient >= 0 AND reserved_coefficient <= quantity_coefficient),
            received_at TEXT NOT NULL, expiry_at TEXT, best_before_at TEXT,
            status TEXT NOT NULL CHECK (status IN
              ('received', 'quarantined', 'released', 'recalled', 'depleted', 'disposed')),
            revision INTEGER NOT NULL CHECK (revision >= 0),
            supplier_id TEXT, supplier_reference TEXT,
            PRIMARY KEY (scope_id, lot_id)
          )
        ''');
        await tx.execute('''
          INSERT INTO inventory_lot
            (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
             quantity_coefficient, quantity_scale, reserved_coefficient,
             received_at, expiry_at, best_before_at, status, revision,
             supplier_id, supplier_reference)
          SELECT scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
                 quantity_coefficient, quantity_scale, reserved_coefficient,
                 received_at, expiry_at, best_before_at, status, revision,
                 supplier_id, supplier_reference
          FROM inventory_lot_v3
        ''');
        await tx.execute('DROP TABLE inventory_lot_v3');
      }
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_stock_movement (
          scope_id TEXT NOT NULL, movement_id TEXT NOT NULL, lot_id TEXT NOT NULL,
          movement_type TEXT NOT NULL CHECK (movement_type IN
            ('issue', 'waste', 'disposal', 'adjustmentIncrease', 'adjustmentDecrease')),
          quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
          quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
          before_coefficient INTEGER NOT NULL CHECK (before_coefficient >= 0),
          after_coefficient INTEGER NOT NULL CHECK (after_coefficient >= 0),
          reason_code TEXT NOT NULL, source_reference TEXT NOT NULL,
          occurred_at TEXT NOT NULL, recorded_at TEXT NOT NULL,
          lot_revision INTEGER NOT NULL CHECK (lot_revision >= 0),
          PRIMARY KEY (scope_id, movement_id)
        )
      ''');
      await tx.execute('''
        CREATE TABLE IF NOT EXISTS inventory_stock_movement_idempotency (
          scope_id TEXT NOT NULL, idempotency_key TEXT NOT NULL,
          fingerprint TEXT NOT NULL, movement_id TEXT NOT NULL,
          created_at TEXT NOT NULL,
          PRIMARY KEY (scope_id, idempotency_key)
        )
      ''');
      await tx.execute('''
        CREATE INDEX IF NOT EXISTS inventory_stock_movement_lot_history
        ON inventory_stock_movement(scope_id, lot_id, lot_revision)
      ''');
      await tx.execute('''
        CREATE INDEX IF NOT EXISTS inventory_outbox_pending
        ON inventory_outbox(state, occurred_at)
      ''');

      if (version < 5) {
        await tx.execute('''
          CREATE TABLE IF NOT EXISTS inventory_reservation_fulfillment (
            scope_id TEXT NOT NULL, fulfillment_id TEXT NOT NULL,
            reservation_id TEXT NOT NULL, idempotency_key TEXT NOT NULL,
            quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
            quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
            occurred_at TEXT NOT NULL, recorded_at TEXT NOT NULL,
            remaining_coefficient INTEGER NOT NULL CHECK (remaining_coefficient >= 0),
            is_complete INTEGER NOT NULL CHECK (is_complete IN (0, 1)),
            PRIMARY KEY (scope_id, fulfillment_id)
          )
        ''');
        await tx.execute('''
          CREATE TABLE IF NOT EXISTS inventory_reservation_fulfillment_allocation (
            scope_id TEXT NOT NULL, fulfillment_id TEXT NOT NULL,
            allocation_index INTEGER NOT NULL CHECK (allocation_index >= 0),
            reservation_id TEXT NOT NULL, lot_id TEXT NOT NULL,
            movement_id TEXT NOT NULL,
            quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
            quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
            lot_revision INTEGER NOT NULL CHECK (lot_revision >= 0),
            PRIMARY KEY (scope_id, fulfillment_id, allocation_index),
            UNIQUE (scope_id, movement_id)
          )
        ''');
        await tx.execute('''
          CREATE TABLE IF NOT EXISTS inventory_reservation_fulfillment_idempotency (
            scope_id TEXT NOT NULL, idempotency_key TEXT NOT NULL,
            fingerprint TEXT NOT NULL, fulfillment_id TEXT NOT NULL,
            created_at TEXT NOT NULL,
            PRIMARY KEY (scope_id, idempotency_key)
          )
        ''');
        await tx.execute('''
          CREATE INDEX IF NOT EXISTS inventory_fulfillment_reservation_history
          ON inventory_reservation_fulfillment(scope_id, reservation_id, recorded_at)
        ''');
      }
      await tx.execute('PRAGMA user_version = $schemaVersion');
    });
  }

  @override
  Future<InventoryLotSnapshot> receive({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReceiptCommand command,
    required String payloadFingerprint,
    required String lotId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) =>
      database.transaction((tx) async {
        if (!scope.warehouseIds.contains(command.warehouseId) ||
            actorId != scope.principalId) {
          throw StateError('Receipt is outside the trusted execution scope.');
        }
        final scopeId = scope.persistenceScope;
        final prior = await tx.query('''
          SELECT fingerprint, lot_id FROM inventory_idempotency
          WHERE scope_id = :scope AND operation = 'receipt'
            AND idempotency_key = :key
        ''', parameters: {'scope': scopeId, 'key': command.idempotencyKey});
        if (prior.isNotEmpty) {
          if (prior.single['fingerprint'] != payloadFingerprint) {
            throw const InventoryIdempotencyConflict();
          }
          final lot = await _findLot(tx, scopeId, prior.single['lot_id'] as String);
          if (lot == null) {
            throw StateError('Committed idempotency result has no lot record.');
          }
          return _snapshot(lot);
        }

        final existingReceipt = await tx.query('''
          SELECT lot_id FROM inventory_receipt
          WHERE scope_id = :scope AND receipt_id = :receipt
        ''', parameters: {'scope': scopeId, 'receipt': command.receiptId});
        if (existingReceipt.isNotEmpty) {
          throw const InventoryReceiptConflict();
        }
        if (command.source != null) {
          final source = command.source!;
          final existingSource = await tx.query('''
            SELECT receipt_id FROM inventory_receipt
            WHERE scope_id = :scope AND source_type = :type
              AND source_id = :source AND source_line_id = :line
          ''', parameters: {
            'scope': scopeId,
            'type': source.kind.code,
            'source': source.sourceId,
            'line': source.sourceLineId,
          });
          if (existingSource.isNotEmpty) {
            throw const InventoryReceiptSourceConflict();
          }
        }
        final receivedAt = command.receivedAt.toUtc().toIso8601String();
        final recorded = recordedAt.toUtc().toIso8601String();
        final expiry = command.expiryAt?.toUtc().toIso8601String();
        final bestBefore = command.bestBeforeAt?.toUtc().toIso8601String();
        await tx.execute('''
          INSERT INTO inventory_idempotency
            (scope_id, operation, idempotency_key, fingerprint, lot_id, created_at)
          VALUES (:scope, 'receipt', :key, :fingerprint, :lot, :created)
        ''', parameters: {
          'scope': scopeId,
          'key': command.idempotencyKey,
          'fingerprint': payloadFingerprint,
          'lot': lotId,
          'created': recorded,
        });
        await tx.execute('''
          INSERT INTO inventory_receipt
            (scope_id, receipt_id, lot_id, product_id, warehouse_id,
             source_supplier_id, source_reference, source_type, source_id,
             source_line_id, received_at, recorded_at)
          VALUES (:scope, :receipt, :lot, :product, :warehouse,
                  :supplier, :reference, :sourceType, :sourceId,
                  :sourceLineId, :received, :recorded)
        ''', parameters: {
          'scope': scopeId,
          'receipt': command.receiptId,
          'lot': lotId,
          'product': command.productId,
          'warehouse': command.warehouseId,
          'supplier': command.supplierId,
          'reference': command.supplierReference,
          'sourceType': command.source?.kind.code,
          'sourceId': command.source?.sourceId,
          'sourceLineId': command.source?.sourceLineId,
          'received': receivedAt,
          'recorded': recorded,
        });
        await tx.execute('''
          INSERT INTO inventory_lot
            (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
             quantity_coefficient, quantity_scale, received_at, expiry_at,
             best_before_at, status, revision, supplier_id, supplier_reference)
          VALUES (:scope, :lot, :product, :warehouse, :lotCode, :unit,
                  :quantity, :scale, :received, :expiry, :bestBefore,
                  'received', 0, :supplier, :reference)
        ''', parameters: {
          'scope': scopeId,
          'lot': lotId,
          'product': command.productId,
          'warehouse': command.warehouseId,
          'lotCode': command.lotCode,
          'unit': command.unitCode,
          'quantity': command.quantity.coefficient,
          'scale': command.quantity.scale,
          'received': receivedAt,
          'expiry': expiry,
          'bestBefore': bestBefore,
          'supplier': command.supplierId,
          'reference': command.supplierReference,
        });
        await tx.execute('''
          INSERT INTO inventory_audit
            (audit_id, scope_id, actor_id, action, resource_type, resource_id,
             aggregate_revision, occurred_at, metadata_json)
          VALUES (:audit, :scope, :actor, 'inventory.receipt.accepted',
                  'inventory_lot', :lot, 0, :recorded, :metadata)
        ''', parameters: {
          'audit': auditId,
          'scope': scopeId,
          'actor': actorId,
          'lot': lotId,
          'recorded': recorded,
          'metadata': jsonEncode({
            'receiptId': command.receiptId,
            'productId': command.productId,
            'warehouseId': command.warehouseId,
            'quantityCoefficient': command.quantity.coefficient,
            'quantityScale': command.quantity.scale,
            'unitCode': command.unitCode,
            if (command.source != null) 'source': {
              'kind': command.source!.kind.code,
              'sourceId': command.source!.sourceId,
              'sourceLineId': command.source!.sourceLineId,
            },
          }),
        });
        await tx.execute('''
          INSERT INTO inventory_outbox
            (event_id, scope_id, aggregate_type, aggregate_id,
             aggregate_revision, event_type, schema_version, occurred_at,
             payload_json)
          VALUES (:event, :scope, 'inventory_lot', :lot, 0,
                  'inventory.lot.received', 1, :recorded, :payload)
        ''', parameters: {
          'event': eventId,
          'scope': scopeId,
          'lot': lotId,
          'recorded': recorded,
          'payload': jsonEncode({
            'receiptId': command.receiptId,
            'lotId': lotId,
            'productId': command.productId,
            'warehouseId': command.warehouseId,
            'quantityCoefficient': command.quantity.coefficient,
            'quantityScale': command.quantity.scale,
            'unitCode': command.unitCode,
            'receivedAt': receivedAt,
            if (command.source != null) 'source': {
              'kind': command.source!.kind.code,
              'sourceId': command.source!.sourceId,
              'sourceLineId': command.source!.sourceLineId,
            },
          }),
        });
        return InventoryLotSnapshot(
          id: lotId,
          productId: command.productId,
          warehouseId: command.warehouseId,
          lotCode: command.lotCode,
          unitCode: command.unitCode,
          onHandQuantity: command.quantity,
          reservedQuantity: InventoryQuantity(
            coefficient: 0,
            scale: command.quantity.scale,
          ),
          receivedAt: command.receivedAt,
          expiryAt: command.expiryAt,
          bestBeforeAt: command.bestBeforeAt,
          status: InventoryLotStatus.received,
          revision: 0,
          supplierId: command.supplierId,
          supplierReference: command.supplierReference,
        );
      });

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
