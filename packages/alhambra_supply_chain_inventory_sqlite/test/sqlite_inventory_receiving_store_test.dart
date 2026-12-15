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
  });
}
