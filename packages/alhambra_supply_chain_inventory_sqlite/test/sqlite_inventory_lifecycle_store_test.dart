import 'dart:io';

import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:alhambra_supply_chain_inventory_sqlite/alhambra_supply_chain_inventory_sqlite.dart';
import 'package:test/test.dart';

InventoryExecutionScope _scope() => InventoryExecutionScope(
      tenantId: 'tenant-1',
      workspaceId: 'workspace-1',
      principalId: 'operator-1',
      warehouseIds: const {'warehouse-1'},
    );

Future<(Directory, Sqlite3Database, SqliteInventoryLifecycleStore)> _open() async {
  final directory = await Directory.systemTemp.createTemp('inventory-lifecycle-');
  final db = Sqlite3Database('${directory.path}/inventory.db');
  await db.open();
  final store = SqliteInventoryLifecycleStore(db);
  await store.initialize();
  return (directory, db, store);
}

void main() {
  group('SqliteInventoryLifecycleStore', () {
    late Directory directory;
    late Sqlite3Database db;
    late SqliteInventoryLifecycleStore store;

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
      String status = 'received',
      String expiry = '2027-01-01T00:00:00.000Z',
    }) async {
      await db.execute('''
        INSERT INTO inventory_lot
          (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
           quantity_coefficient, quantity_scale, reserved_coefficient,
           received_at, expiry_at, status, revision)
        VALUES ('8:tenant-111:workspace-1', :lot, 'product-1', 'warehouse-1',
                'LOT-1', 'kg', 1000, 3, 0, '2026-12-15T00:00:00.000Z',
                :expiry, :status, 0)
      ''', parameters: {'lot': lotId, 'expiry': expiry, 'status': status});
    }

    Future<InventoryLotSnapshot> change({
      String key = 'status-key',
      String fingerprint = 'sha256:v1:status',
      String lotId = 'lot-1',
      InventoryLotStatus target = InventoryLotStatus.released,
      int revision = 0,
      String? evidence = 'qa-report-1',
      String reason = 'quality_passed',
      String auditId = 'audit-1',
      String eventId = 'event-1',
    }) => store.changeStatus(
          scope: _scope(),
          actorId: 'operator-1',
          command: InventoryLotStatusChangeCommand(
            idempotencyKey: key,
            lotId: lotId,
            expectedRevision: revision,
            targetStatus: target,
            occurredAt: DateTime.utc(2026, 12, 15, 10),
            reasonCode: reason,
            sourceReference: evidence,
          ),
          payloadFingerprint: fingerprint,
          auditId: auditId,
          eventId: eventId,
          recordedAt: DateTime.utc(2026, 12, 15, 10, 1),
        );

    test('quality release commits status, revision, idempotency, audit and outbox atomically', () async {
      await insertLot();
      final released = await change();
      expect(released.status, InventoryLotStatus.released);
      expect(released.revision, 1);
      for (final table in ['inventory_idempotency', 'inventory_audit', 'inventory_outbox']) {
        expect((await db.query('SELECT COUNT(*) AS n FROM $table')).single['n'], 1);
      }
    });

    test('same-key replay returns the current lot without duplicate effects', () async {
      await insertLot();
      await change();
      final replay = await change(auditId: 'audit-2', eventId: 'event-2');
      expect(replay.status, InventoryLotStatus.released);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('idempotent replay still enforces current warehouse scope', () async {
      await insertLot();
      await change();
      final restrictedScope = InventoryExecutionScope(
        tenantId: 'tenant-1',
        workspaceId: 'workspace-1',
        principalId: 'operator-1',
        warehouseIds: const {'warehouse-2'},
      );
      await expectLater(
        store.changeStatus(
          scope: restrictedScope,
          actorId: 'operator-1',
          command: InventoryLotStatusChangeCommand(
            idempotencyKey: 'status-key',
            lotId: 'lot-1',
            expectedRevision: 0,
            targetStatus: InventoryLotStatus.released,
            occurredAt: DateTime.utc(2026, 12, 15, 10),
            reasonCode: 'quality_passed',
            sourceReference: 'qa-report-1',
          ),
          payloadFingerprint: 'sha256:v1:status',
          auditId: 'audit-replay',
          eventId: 'event-replay',
          recordedAt: DateTime.utc(2026, 12, 15, 10, 2),
        ),
        throwsStateError,
      );
    });

    test('same key with a different fingerprint conflicts', () async {
      await insertLot();
      await change();
      await expectLater(
        change(fingerprint: 'sha256:v1:other'),
        throwsA(isA<InventoryIdempotencyConflict>()),
      );
    });

    test('expired lots cannot be quality released', () async {
      await insertLot(expiry: '2026-12-15T09:00:00.000Z');
      await expectLater(change(), throwsA(isA<InventoryLotLifecycleConflict>()));
      expect((await db.query("SELECT status FROM inventory_lot WHERE lot_id = 'lot-1'")).single['status'], 'received');
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 0);
    });

    test('illegal transitions and stale revisions are rejected', () async {
      await insertLot(status: 'recalled');
      await expectLater(change(), throwsA(isA<InventoryLotLifecycleConflict>()));
      await insertLot(lotId: 'lot-2');
      await expectLater(change(lotId: 'lot-2', revision: 3), throwsA(isA<InventoryLotLifecycleConflict>()));
    });

    test('recall freezes lot for future reservations without changing balances', () async {
      await insertLot(status: 'released');
      final recalled = await change(
        target: InventoryLotStatus.recalled,
        revision: 0,
        reason: 'supplier_recall',
        evidence: 'recall-case-12',
      );
      expect(recalled.status, InventoryLotStatus.recalled);
      expect(recalled.availableQuantity.coefficient, 1000);
      expect(recalled.revision, 1);
    });

    test('outbox failure rolls back lifecycle and idempotency effects', () async {
      await insertLot();
      await db.execute('''
        CREATE TRIGGER reject_inventory_lifecycle_outbox
        BEFORE INSERT ON inventory_outbox
        BEGIN SELECT RAISE(ABORT, 'injected outbox failure'); END
      ''');
      await expectLater(change(), throwsException);
      expect((await db.query("SELECT status FROM inventory_lot WHERE lot_id = 'lot-1'")).single['status'], 'received');
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_idempotency')).single['n'], 0);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 0);
    });

    test('tenant scope cannot mutate another tenant lot', () async {
      await insertLot();
      final otherScope = InventoryExecutionScope(
        tenantId: 'tenant-2',
        workspaceId: 'workspace-1',
        principalId: 'operator-1',
        warehouseIds: const {'warehouse-1'},
      );
      await expectLater(
        store.changeStatus(
          scope: otherScope,
          actorId: 'operator-1',
          command: InventoryLotStatusChangeCommand(
            idempotencyKey: 'other-tenant',
            lotId: 'lot-1',
            expectedRevision: 0,
            targetStatus: InventoryLotStatus.released,
            occurredAt: DateTime.utc(2026, 12, 15),
            reasonCode: 'quality_passed',
            sourceReference: 'qa-report',
          ),
          payloadFingerprint: 'sha256:v1:other',
          auditId: 'audit-other',
          eventId: 'event-other',
          recordedAt: DateTime.utc(2026, 12, 15),
        ),
        throwsA(isA<InventoryLotLifecycleConflict>()),
      );
    });
  });
}
