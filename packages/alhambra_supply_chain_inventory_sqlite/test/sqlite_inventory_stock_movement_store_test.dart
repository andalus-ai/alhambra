import 'dart:io';

import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:alhambra_supply_chain_inventory_sqlite/alhambra_supply_chain_inventory_sqlite.dart';
import 'package:test/test.dart';

InventoryExecutionScope _scope({Set<String> warehouses = const {'warehouse-1'}}) =>
    InventoryExecutionScope(
      tenantId: 'tenant-1',
      workspaceId: 'workspace-1',
      principalId: 'operator-1',
      warehouseIds: warehouses,
    );

Future<(Directory, Sqlite3Database, SqliteInventoryStockMovementStore)> _open() async {
  final directory = await Directory.systemTemp.createTemp('inventory-movement-');
  final db = Sqlite3Database('${directory.path}/inventory.db');
  await db.open();
  final store = SqliteInventoryStockMovementStore(db);
  await store.initialize();
  return (directory, db, store);
}

void main() {
  group('SqliteInventoryStockMovementStore', () {
    late Directory directory;
    late Sqlite3Database db;
    late SqliteInventoryStockMovementStore store;

    setUp(() async {
      final opened = await _open();
      directory = opened.$1;
      db = opened.$2;
      store = opened.$3;
    });

    tearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });

    Future<void> insertLot({
      String lotId = 'lot-1',
      int quantity = 1000,
      int reserved = 0,
      int revision = 0,
      String status = 'released',
    }) async {
      await db.execute('''
        INSERT INTO inventory_lot
          (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
           quantity_coefficient, quantity_scale, reserved_coefficient,
           received_at, status, revision)
        VALUES ('8:tenant-111:workspace-1', :lot, 'product-1', 'warehouse-1',
                'LOT-1', 'kg', :quantity, 3, :reserved,
                '2026-12-15T00:00:00.000Z', :status, :revision)
      ''', parameters: {
        'lot': lotId,
        'quantity': quantity,
        'reserved': reserved,
        'status': status,
        'revision': revision,
      });
    }

    Future<InventoryStockMovement> move({
      String key = 'move-1',
      String fingerprint = 'sha256:v1:move',
      String lotId = 'lot-1',
      InventoryStockMovementType type = InventoryStockMovementType.issue,
      int quantity = 250,
      int revision = 0,
      String movementId = 'movement-1',
      String auditId = 'audit-1',
      String eventId = 'event-1',
      InventoryExecutionScope? scope,
    }) => store.recordMovement(
          scope: scope ?? _scope(),
          actorId: 'operator-1',
          command: InventoryStockMovementCommand(
            idempotencyKey: key,
            lotId: lotId,
            expectedRevision: revision,
            type: type,
            quantity: InventoryQuantity(coefficient: quantity, scale: 3),
            occurredAt: DateTime.utc(2026, 12, 16, 9),
            reasonCode: type.name,
            sourceReference: 'source-$key',
          ),
          payloadFingerprint: fingerprint,
          movementId: movementId,
          auditId: auditId,
          eventId: eventId,
          recordedAt: DateTime.utc(2026, 12, 16, 9, 1),
        );

    test('issue atomically updates lot and appends movement, audit and outbox', () async {
      await insertLot();
      final result = await move();
      expect(result.beforeQuantity.coefficient, 1000);
      expect(result.afterQuantity.coefficient, 750);
      expect(result.lotRevision, 1);
      final lot = (await db.query("SELECT * FROM inventory_lot WHERE lot_id = 'lot-1'")).single;
      expect(lot['quantity_coefficient'], 750);
      expect(lot['revision'], 1);
      for (final table in ['inventory_stock_movement', 'inventory_stock_movement_idempotency', 'inventory_audit', 'inventory_outbox']) {
        expect((await db.query('SELECT COUNT(*) AS n FROM $table')).single['n'], 1);
      }
    });

    test('available balance protects outstanding reservations', () async {
      await insertLot(quantity: 1000, reserved: 400);
      await expectLater(
        move(quantity: 601),
        throwsA(isA<InventoryStockMovementConflict>()),
      );
      expect((await db.query("SELECT quantity_coefficient FROM inventory_lot WHERE lot_id = 'lot-1'")).single['quantity_coefficient'], 1000);
      final valid = await move(quantity: 600);
      expect(valid.afterQuantity.coefficient, 400);
      expect((await db.query("SELECT reserved_coefficient FROM inventory_lot WHERE lot_id = 'lot-1'")).single['reserved_coefficient'], 400);
    });

    test('same-key replay returns original movement and does not duplicate effects', () async {
      await insertLot();
      final first = await move();
      final replay = await move(movementId: 'movement-ignored', auditId: 'audit-ignored', eventId: 'event-ignored');
      expect(replay.id, first.id);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_stock_movement')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('same key with a different fingerprint conflicts', () async {
      await insertLot();
      await move();
      await expectLater(
        move(fingerprint: 'sha256:v1:changed'),
        throwsA(isA<InventoryIdempotencyConflict>()),
      );
    });

    test('zero balance transitions to depleted and disposal transitions to disposed', () async {
      await insertLot(lotId: 'lot-depleted');
      final depleted = await move(
        lotId: 'lot-depleted',
        quantity: 1000,
        revision: 0,
        key: 'deplete',
        movementId: 'movement-deplete',
        auditId: 'audit-deplete',
        eventId: 'event-deplete',
      );
      expect(depleted.afterQuantity.coefficient, 0);
      expect((await db.query("SELECT status FROM inventory_lot WHERE lot_id = 'lot-depleted'")).single['status'], 'depleted');

      await insertLot(lotId: 'lot-disposed', status: 'quarantined');
      await move(
        lotId: 'lot-disposed',
        type: InventoryStockMovementType.disposal,
        quantity: 1000,
        key: 'dispose',
        movementId: 'movement-dispose',
        auditId: 'audit-dispose',
        eventId: 'event-dispose',
      );
      expect((await db.query("SELECT status FROM inventory_lot WHERE lot_id = 'lot-disposed'")).single['status'], 'disposed');
    });

    test('adjustment increase records a positive correction', () async {
      await insertLot();
      final result = await move(
        type: InventoryStockMovementType.adjustmentIncrease,
        quantity: 125,
        key: 'adjust-up',
      );
      expect(result.afterQuantity.coefficient, 1125);
      expect(result.type, InventoryStockMovementType.adjustmentIncrease);
    });

    test('issue requires released status and warehouse membership', () async {
      await insertLot(status: 'quarantined');
      await expectLater(move(), throwsA(isA<InventoryStockMovementConflict>()));
      await insertLot(lotId: 'lot-2');
      await expectLater(
        move(
          lotId: 'lot-2',
          scope: _scope(warehouses: {'warehouse-2'}),
          key: 'other-warehouse',
        ),
        throwsStateError,
      );
    });

    test('outbox failure rolls back stock, movement, idempotency and audit', () async {
      await insertLot();
      await db.execute('''
        CREATE TRIGGER reject_inventory_movement_outbox
        BEFORE INSERT ON inventory_outbox
        BEGIN SELECT RAISE(ABORT, 'injected movement outbox failure'); END
      ''');
      await expectLater(move(), throwsException);
      expect((await db.query("SELECT quantity_coefficient FROM inventory_lot WHERE lot_id = 'lot-1'")).single['quantity_coefficient'], 1000);
      for (final table in ['inventory_stock_movement', 'inventory_idempotency', 'inventory_audit']) {
        expect((await db.query('SELECT COUNT(*) AS n FROM $table')).single['n'], 0);
      }
    });

    test('v3 schema migrates to v4 and preserves lots', () async {
      final oldDirectory = await Directory.systemTemp.createTemp('inventory-v3-');
      final oldDb = Sqlite3Database('${oldDirectory.path}/inventory.db');
      await oldDb.open();
      addTearDown(() async {
        await oldDb.close();
        await oldDirectory.delete(recursive: true);
      });
      await oldDb.execute('''
        CREATE TABLE inventory_lot (
          scope_id TEXT NOT NULL, lot_id TEXT NOT NULL, product_id TEXT NOT NULL,
          warehouse_id TEXT NOT NULL, lot_code TEXT NOT NULL, unit_code TEXT NOT NULL,
          quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
          quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
          reserved_coefficient INTEGER NOT NULL DEFAULT 0 CHECK (reserved_coefficient >= 0 AND reserved_coefficient <= quantity_coefficient),
          received_at TEXT NOT NULL, expiry_at TEXT, best_before_at TEXT,
          status TEXT NOT NULL CHECK (status IN ('received','quarantined','released','recalled','depleted','disposed')),
          revision INTEGER NOT NULL CHECK (revision >= 0), supplier_id TEXT, supplier_reference TEXT,
          PRIMARY KEY (scope_id, lot_id)
        )
      ''');
      await oldDb.execute('''
        INSERT INTO inventory_lot
          (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
           quantity_coefficient, quantity_scale, received_at, status, revision)
        VALUES ('8:tenant-111:workspace-1', 'legacy-lot', 'product-1', 'warehouse-1',
                'LEGACY', 'kg', 1000, 3, '2026-12-15T00:00:00.000Z', 'released', 0)
      ''');
      await oldDb.execute('PRAGMA user_version = 3');
      await SqliteInventoryStockMovementStore(oldDb).initialize();
      expect((await oldDb.query('PRAGMA user_version')).single.values.first, 4);
      await oldDb.execute("UPDATE inventory_lot SET quantity_coefficient = 0, status = 'depleted' WHERE lot_id = 'legacy-lot'");
      expect((await oldDb.query("SELECT quantity_coefficient FROM inventory_lot WHERE lot_id = 'legacy-lot'")).single['quantity_coefficient'], 0);
      expect((await oldDb.query("SELECT COUNT(*) AS n FROM inventory_stock_movement")).single['n'], 0);
    });
  });
}
