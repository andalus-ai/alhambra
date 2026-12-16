import 'dart:io';

import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:alhambra_supply_chain_inventory_sqlite/alhambra_supply_chain_inventory_sqlite.dart';
import 'package:test/test.dart';

InventoryExecutionScope _scope(String tenant) => InventoryExecutionScope(
      tenantId: tenant,
      workspaceId: 'workspace-1',
      principalId: 'operator-1',
      warehouseIds: const {'warehouse-1'},
    );

InventoryLotReceiptCommand _command({
  String key = 'request-1',
  String receipt = 'receipt-1',
  String supplier = 'supplier-1',
  String reference = 'delivery-1',
  InventoryReceiptSource? source,
}) =>
    InventoryLotReceiptCommand(
      idempotencyKey: key,
      receiptId: receipt,
      productId: 'product-1',
      warehouseId: 'warehouse-1',
      lotCode: 'LOT-001',
      unitCode: 'kg',
      quantity: InventoryQuantity(coefficient: 1250, scale: 3),
      receivedAt: DateTime.utc(2026, 12, 15, 9),
      supplierId: supplier,
      supplierReference: reference,
      source: source,
    );

Future<(Directory, Sqlite3Database, SqliteInventoryReceivingStore)> _open() async {
  final directory = await Directory.systemTemp.createTemp('inventory-receiving-');
  final db = Sqlite3Database('${directory.path}/inventory.db');
  await db.open();
  final store = SqliteInventoryReceivingStore(db);
  await store.initialize();
  return (directory, db, store);
}

void main() {
  group('SqliteInventoryReceivingStore', () {
    late Directory directory;
    late Sqlite3Database db;
    late SqliteInventoryReceivingStore store;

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

    Future<InventoryLotSnapshot> receive({
      String tenant = 'tenant-a',
      InventoryLotReceiptCommand? command,
      String fingerprint = 'sha256:v1:abc',
      String lot = 'lot-1',
      String audit = 'audit-1',
      String event = 'event-1',
    }) =>
        store.receive(
          scope: _scope(tenant),
          actorId: 'operator-1',
          command: command ?? _command(),
          payloadFingerprint: fingerprint,
          lotId: lot,
          auditId: audit,
          eventId: event,
          recordedAt: DateTime.utc(2026, 12, 15, 9, 1),
        );

    test('commits receipt, lot, idempotency, audit and outbox together', () async {
      final lot = await receive();
      expect(lot.id, 'lot-1');
      expect(lot.onHandQuantity.coefficient, 1250);
      expect(lot.status, InventoryLotStatus.received);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_receipt')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_lot')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_idempotency')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('identical idempotent replay returns original lot without extra effects', () async {
      final first = await receive();
      final replay = await receive(lot: 'must-not-be-used', audit: 'audit-2', event: 'event-2');
      expect(replay.id, first.id);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_lot')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('same key with changed fingerprint is rejected', () async {
      await receive();
      await expectLater(
        receive(fingerprint: 'sha256:v1:changed'),
        throwsA(isA<InventoryIdempotencyConflict>()),
      );
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_lot')).single['n'], 1);
    });

    test('supplier reference metadata may repeat until typed source-line identity exists', () async {
      await receive();
      await receive(
        command: _command(key: 'request-2', receipt: 'receipt-2'),
        fingerprint: 'sha256:v1:request-2',
        lot: 'lot-2',
        audit: 'audit-2',
        event: 'event-2',
      );
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_receipt')).single['n'], 2);
    });


    test('typed source line identity rejects a second receipt in the same scope', () async {
      final source = InventoryReceiptSource(
        kind: InventoryReceiptSourceKind.purchaseOrderLine,
        sourceId: 'po-42',
        sourceLineId: 'line-7',
      );
      await receive(command: _command(source: source));
      await expectLater(
        receive(
          command: _command(key: 'request-2', receipt: 'receipt-2', source: source),
          fingerprint: 'sha256:v1:second-receipt',
          lot: 'lot-2',
          audit: 'audit-2',
          event: 'event-2',
        ),
        throwsA(isA<InventoryReceiptSourceConflict>()),
      );
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_lot')).single['n'], 1);
    });

    test('distinct lines in one document and another tenant source are accepted', () async {
      final firstSource = InventoryReceiptSource(
        kind: InventoryReceiptSourceKind.supplierDeliveryLine,
        sourceId: 'delivery-88',
        sourceLineId: 'line-1',
      );
      final secondSource = InventoryReceiptSource(
        kind: InventoryReceiptSourceKind.supplierDeliveryLine,
        sourceId: 'delivery-88',
        sourceLineId: 'line-2',
      );
      await receive(command: _command(source: firstSource));
      await receive(
        command: _command(key: 'request-2', receipt: 'receipt-2', source: secondSource),
        fingerprint: 'sha256:v1:line-2',
        lot: 'lot-2',
        audit: 'audit-2',
        event: 'event-2',
      );
      await receive(
        tenant: 'tenant-b',
        command: _command(source: firstSource),
        fingerprint: 'sha256:v1:tenant-b',
        lot: 'lot-tenant-b',
        audit: 'audit-tenant-b',
        event: 'event-tenant-b',
      );
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_lot')).single['n'], 3);
    });

    test('upgrades the version 1 receipt and lot schema to version 4', () async {
      final legacyDirectory = await Directory.systemTemp.createTemp('inventory-v1-');
      final legacyDb = Sqlite3Database('${legacyDirectory.path}/inventory.db');
      await legacyDb.open();
      addTearDown(() async {
        await legacyDb.close();
        await legacyDirectory.delete(recursive: true);
      });
      await legacyDb.execute('''
        CREATE TABLE inventory_receipt (
          scope_id TEXT NOT NULL,
          receipt_id TEXT NOT NULL,
          lot_id TEXT NOT NULL,
          product_id TEXT NOT NULL,
          warehouse_id TEXT NOT NULL,
          source_supplier_id TEXT,
          source_reference TEXT,
          received_at TEXT NOT NULL,
          recorded_at TEXT NOT NULL,
          PRIMARY KEY (scope_id, receipt_id),
          UNIQUE (scope_id, lot_id)
        )
      ''');
      await legacyDb.execute('''
        CREATE TABLE inventory_lot (
          scope_id TEXT NOT NULL,
          lot_id TEXT NOT NULL,
          product_id TEXT NOT NULL,
          warehouse_id TEXT NOT NULL,
          lot_code TEXT NOT NULL,
          unit_code TEXT NOT NULL,
          quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
          quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
          reserved_coefficient INTEGER NOT NULL DEFAULT 0 CHECK (reserved_coefficient = 0),
          received_at TEXT NOT NULL,
          expiry_at TEXT,
          best_before_at TEXT,
          status TEXT NOT NULL CHECK (status = 'received'),
          revision INTEGER NOT NULL CHECK (revision = 0),
          supplier_id TEXT,
          supplier_reference TEXT,
          PRIMARY KEY (scope_id, lot_id)
        )
      ''');
      await legacyDb.execute('''
        INSERT INTO inventory_lot
          (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
           quantity_coefficient, quantity_scale, received_at, status, revision)
        VALUES ('8:tenant-a11:workspace-1', 'legacy-lot', 'product-1', 'warehouse-1',
                'LEGACY-1', 'kg', 1000, 3, '2026-12-15T09:00:00.000Z', 'received', 0)
      ''');
      await legacyDb.execute('PRAGMA user_version = 1');
      final legacyStore = SqliteInventoryReceivingStore(legacyDb);
      await legacyStore.initialize();
      final version = await legacyDb.query('PRAGMA user_version');
      expect(version.single.values.first, 4);
      final columns = await legacyDb.query('PRAGMA table_info(inventory_receipt)');
      expect(columns.map((row) => row['name']), containsAll(['source_type', 'source_id', 'source_line_id']));
      await legacyDb.execute("UPDATE inventory_lot SET status = 'released', reserved_coefficient = 250, revision = 1 WHERE lot_id = 'legacy-lot'");
      final migratedLot = await legacyDb.query("SELECT * FROM inventory_lot WHERE lot_id = 'legacy-lot'");
      expect(migratedLot.single['status'], 'released');
      expect(migratedLot.single['reserved_coefficient'], 250);
    });

    test('scope partitions identical receipt and idempotency keys', () async {
      await receive();
      final other = await receive(
        tenant: 'tenant-b',
        lot: 'lot-tenant-b',
        audit: 'audit-tenant-b',
        event: 'event-tenant-b',
      );
      expect(other.id, 'lot-1');
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_lot')).single['n'], 2);
    });

    test('outbox failure rolls back all receipt effects', () async {
      await db.execute('''
        CREATE TRIGGER reject_inventory_outbox
        BEFORE INSERT ON inventory_outbox
        BEGIN SELECT RAISE(ABORT, 'injected outbox failure'); END
      ''');
      await expectLater(receive(), throwsException);
      for (final table in [
        'inventory_receipt',
        'inventory_lot',
        'inventory_idempotency',
        'inventory_audit',
        'inventory_outbox',
      ]) {
        expect(
          (await db.query('SELECT COUNT(*) AS n FROM $table')).single['n'],
          0,
          reason: '$table must roll back',
        );
      }
    });


    test('competing independent connections commit one idempotent receipt', () async {
      final secondDb = Sqlite3Database('${directory.path}/inventory.db');
      await secondDb.open();
      addTearDown(secondDb.close);
      final secondStore = SqliteInventoryReceivingStore(secondDb);
      await secondStore.initialize();

      final command = _command(key: 'concurrent-request');
      final firstFuture = store.receive(
        scope: _scope('tenant-a'),
        actorId: 'operator-1',
        command: command,
        payloadFingerprint: 'sha256:v1:concurrent',
        lotId: 'lot-first',
        auditId: 'audit-first',
        eventId: 'event-first',
        recordedAt: DateTime.utc(2026, 12, 15, 9, 2),
      );
      final secondFuture = secondStore.receive(
        scope: _scope('tenant-a'),
        actorId: 'operator-1',
        command: command,
        payloadFingerprint: 'sha256:v1:concurrent',
        lotId: 'lot-second',
        auditId: 'audit-second',
        eventId: 'event-second',
        recordedAt: DateTime.utc(2026, 12, 15, 9, 2),
      );
      final results = await Future.wait([firstFuture, secondFuture]);
      expect(results[0].id, results[1].id);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_lot')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('reopened database preserves the committed lot and replay result', () async {
      final first = await receive();
      await db.close();
      db = Sqlite3Database('${directory.path}/inventory.db');
      await db.open();
      store = SqliteInventoryReceivingStore(db);
      await store.initialize();
      final replay = await receive(lot: 'new-lot', audit: 'new-audit', event: 'new-event');
      expect(replay.id, first.id);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('upgrades the M24 version 2 schema to version 4 without losing typed receipt sources', () async {
      final legacyDirectory = await Directory.systemTemp.createTemp('inventory-v2-');
      final legacyDb = Sqlite3Database('${legacyDirectory.path}/inventory.db');
      await legacyDb.open();
      addTearDown(() async {
        await legacyDb.close();
        await legacyDirectory.delete(recursive: true);
      });
      await legacyDb.execute('''
        CREATE TABLE inventory_receipt (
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
      await legacyDb.execute('''
        CREATE TABLE inventory_lot (
          scope_id TEXT NOT NULL,
          lot_id TEXT NOT NULL,
          product_id TEXT NOT NULL,
          warehouse_id TEXT NOT NULL,
          lot_code TEXT NOT NULL,
          unit_code TEXT NOT NULL,
          quantity_coefficient INTEGER NOT NULL CHECK (quantity_coefficient > 0),
          quantity_scale INTEGER NOT NULL CHECK (quantity_scale BETWEEN 0 AND 9),
          reserved_coefficient INTEGER NOT NULL DEFAULT 0 CHECK (reserved_coefficient = 0),
          received_at TEXT NOT NULL,
          expiry_at TEXT,
          best_before_at TEXT,
          status TEXT NOT NULL CHECK (status = 'received'),
          revision INTEGER NOT NULL CHECK (revision = 0),
          supplier_id TEXT,
          supplier_reference TEXT,
          PRIMARY KEY (scope_id, lot_id)
        )
      ''');
      await legacyDb.execute('''
        INSERT INTO inventory_receipt
          (scope_id, receipt_id, lot_id, product_id, warehouse_id,
           source_type, source_id, source_line_id, received_at, recorded_at)
        VALUES ('8:tenant-a11:workspace-1', 'receipt-old', 'lot-old',
                'product-1', 'warehouse-1', 'purchase_order_line',
                'po-10', 'line-2', '2026-12-15T09:00:00.000Z',
                '2026-12-15T09:01:00.000Z')
      ''');
      await legacyDb.execute('PRAGMA user_version = 2');
      await SqliteInventoryReceivingStore(legacyDb).initialize();
      final version = await legacyDb.query('PRAGMA user_version');
      expect(version.single.values.first, 4);
      final receipt = await legacyDb.query(
        "SELECT source_type, source_id, source_line_id FROM inventory_receipt WHERE receipt_id = 'receipt-old'",
      );
      expect(receipt.single['source_type'], 'purchase_order_line');
      expect(receipt.single['source_id'], 'po-10');
      expect(receipt.single['source_line_id'], 'line-2');
    });

  });
}
