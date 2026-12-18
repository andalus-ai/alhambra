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

InventoryLotReservationCommand _command({
  String key = 'reserve-1',
  int quantity = 800,
}) =>
    InventoryLotReservationCommand(
      idempotencyKey: key,
      productId: 'product-1',
      warehouseId: 'warehouse-1',
      unitCode: 'kg',
      quantity: InventoryQuantity(coefficient: quantity, scale: 3),
      requestedAt: DateTime.utc(2026, 12, 15, 9),
    );

void main() {
  group('SqliteInventoryReservationStore', () {
    late Directory directory;
    late Sqlite3Database db;
    late SqliteInventoryReservationStore store;

    setUp(() async {
      directory = await Directory.systemTemp.createTemp('inventory-reservation-');
      db = Sqlite3Database('${directory.path}/inventory.db');
      await db.open();
      store = SqliteInventoryReservationStore(db);
      await store.initialize();
    });

    tearDown(() async {
      await db.close();
      await directory.delete(recursive: true);
    });

    Future<void> seedLot({
      required String id,
      required int quantity,
      required String expiry,
      int reserved = 0,
      String tenant = 'tenant-a',
      String status = 'released',
    }) =>
        db.execute('''
          INSERT INTO inventory_lot
            (scope_id, lot_id, product_id, warehouse_id, lot_code, unit_code,
             quantity_coefficient, quantity_scale, reserved_coefficient,
             received_at, expiry_at, status, revision)
          VALUES (:scope, :lot, 'product-1', 'warehouse-1', :code, 'kg',
                  :quantity, 3, :reserved, '2026-12-01T00:00:00.000Z',
                  :expiry, :status, 0)
        ''', parameters: {
          'scope': _scope(tenant).persistenceScope,
          'lot': id,
          'code': id,
          'quantity': quantity,
          'reserved': reserved,
          'expiry': expiry.isEmpty ? null : expiry,
          'status': status,
        });

    Future<InventoryLotReservation> reserve({
      String tenant = 'tenant-a',
      InventoryLotReservationCommand? command,
      String fingerprint = 'sha256:v1:reserve',
      String reservation = 'reservation-1',
      String audit = 'audit-1',
      String event = 'event-1',
      SqliteInventoryReservationStore? target,
    }) =>
        (target ?? store).reserve(
          scope: _scope(tenant),
          actorId: 'operator-1',
          command: command ?? _command(),
          payloadFingerprint: fingerprint,
          reservationId: reservation,
          auditId: audit,
          eventId: event,
          recordedAt: DateTime.utc(2026, 12, 15, 9, 1),
        );

    test('allocates FEFO across lots and increments lot revisions atomically', () async {
      await seedLot(id: 'lot-late', quantity: 700, expiry: '2027-01-10T00:00:00.000Z');
      await seedLot(id: 'lot-early', quantity: 500, expiry: '2026-12-20T00:00:00.000Z');
      await seedLot(id: 'lot-no-expiry', quantity: 900, expiry: '');
      final result = await reserve();
      expect(result.allocations.map((a) => a.lotId), ['lot-early', 'lot-late']);
      expect(result.allocations.map((a) => a.quantity.coefficient), [500, 300]);
      expect(result.quantity.coefficient, 800);
      final rows = await db.query('''
        SELECT lot_id, reserved_coefficient, revision
        FROM inventory_lot ORDER BY lot_id
      ''');
      final byId = {for (final row in rows) row['lot_id']: row};
      expect(byId['lot-early']!['reserved_coefficient'], 500);
      expect(byId['lot-late']!['reserved_coefficient'], 300);
      expect(byId['lot-no-expiry']!['reserved_coefficient'], 0);
      expect(byId['lot-early']!['revision'], 1);
      expect(byId['lot-late']!['revision'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('insufficient eligible stock leaves no partial reservation or side effects', () async {
      await seedLot(id: 'lot-small', quantity: 500, expiry: '2027-01-10T00:00:00.000Z');
      await expectLater(
        reserve(command: _command(quantity: 501)),
        throwsA(isA<InventoryInsufficientStock>()),
      );
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_reservation')).single['n'], 0);
      expect((await db.query('SELECT reserved_coefficient FROM inventory_lot')).single['reserved_coefficient'], 0);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 0);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 0);
    });

    test('expired, quarantined and received lots are excluded', () async {
      await seedLot(id: 'expired', quantity: 1000, expiry: '2026-12-14T00:00:00.000Z');
      await seedLot(id: 'quarantined', quantity: 1000, expiry: '2027-01-01T00:00:00.000Z', status: 'quarantined');
      await seedLot(id: 'received', quantity: 1000, expiry: '2027-01-01T00:00:00.000Z', status: 'received');
      await expectLater(reserve(), throwsA(isA<InventoryInsufficientStock>()));
    });

    test('same idempotency key replays original reservation and changed payload conflicts', () async {
      await seedLot(id: 'lot-1', quantity: 1500, expiry: '2027-01-01T00:00:00.000Z');
      final first = await reserve();
      final replay = await reserve(reservation: 'must-not-be-used', audit: 'audit-2', event: 'event-2');
      expect(replay.id, first.id);
      expect(replay.idempotencyKey, 'reserve-1');
      await expectLater(
        reserve(fingerprint: 'sha256:v1:changed', reservation: 'reservation-3'),
        throwsA(isA<InventoryReservationIdempotencyConflict>()),
      );
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_reservation')).single['n'], 1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 1);
    });

    test('release restores available quantity and is idempotent', () async {
      await seedLot(id: 'lot-1', quantity: 1200, expiry: '2027-01-01T00:00:00.000Z');
      final reservation = await reserve(command: _command(quantity: 700));
      final releaseCommand = InventoryLotReservationReleaseCommand(
        idempotencyKey: 'release-1',
        reservationId: reservation.id,
        occurredAt: DateTime.utc(2026, 12, 15, 10),
        reasonCode: 'order-cancelled',
      );
      final released = await store.release(
        scope: _scope('tenant-a'),
        actorId: 'operator-1',
        command: releaseCommand,
        payloadFingerprint: 'sha256:v1:release',
        auditId: 'audit-release',
        eventId: 'event-release',
        recordedAt: DateTime.utc(2026, 12, 15, 10, 1),
      );
      expect(released.status, InventoryLotReservationStatus.released);
      expect(released.releasedAt, DateTime.utc(2026, 12, 15, 10));
      final lot = (await db.query('SELECT reserved_coefficient, revision FROM inventory_lot')).single;
      expect(lot['reserved_coefficient'], 0);
      expect(lot['revision'], 2);
      final replay = await store.release(
        scope: _scope('tenant-a'),
        actorId: 'operator-1',
        command: releaseCommand,
        payloadFingerprint: 'sha256:v1:release',
        auditId: 'audit-release-2',
        eventId: 'event-release-2',
        recordedAt: DateTime.utc(2026, 12, 15, 10, 2),
      );
      expect(replay.status, InventoryLotReservationStatus.released);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 2);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_outbox')).single['n'], 2);
    });

    test('reservation is tenant scoped', () async {
      await seedLot(id: 'lot-1', quantity: 1000, expiry: '2027-01-01T00:00:00.000Z');
      await expectLater(
        reserve(tenant: 'tenant-b'),
        throwsA(isA<InventoryInsufficientStock>()),
      );
      expect((await db.query('SELECT reserved_coefficient FROM inventory_lot')).single['reserved_coefficient'], 0);
    });

    test('competing connections cannot over-reserve the same lot', () async {
      await seedLot(id: 'lot-1', quantity: 1000, expiry: '2027-01-01T00:00:00.000Z');
      final secondDb = Sqlite3Database('${directory.path}/inventory.db');
      await secondDb.open();
      addTearDown(secondDb.close);
      final secondStore = SqliteInventoryReservationStore(secondDb);
      await secondStore.initialize();
      final firstFuture = reserve(
        command: _command(key: 'request-a', quantity: 700),
        reservation: 'reservation-a',
      ).then<Object?>((value) => value, onError: (Object error) => error);
      final secondFuture = reserve(
        command: _command(key: 'request-b', quantity: 700),
        reservation: 'reservation-b',
        target: secondStore,
        audit: 'audit-b',
        event: 'event-b',
      ).then<Object?>((value) => value, onError: (Object error) => error);
      final results = await Future.wait([firstFuture, secondFuture]);
      expect(results.whereType<InventoryLotReservation>().length, 1);
      expect(results.whereType<InventoryInsufficientStock>().length, 1);
      expect((await db.query('SELECT reserved_coefficient FROM inventory_lot')).single['reserved_coefficient'], 700);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_reservation')).single['n'], 1);
    });

    test('outbox failure rolls back reservation and lot balance changes', () async {
      await seedLot(id: 'lot-1', quantity: 1000, expiry: '2027-01-01T00:00:00.000Z');
      await db.execute('''
        CREATE TRIGGER reject_reservation_outbox
        BEFORE INSERT ON inventory_outbox
        WHEN NEW.event_type = 'inventory.reservation.created'
        BEGIN SELECT RAISE(ABORT, 'injected reservation outbox failure'); END
      ''');
      await expectLater(reserve(), throwsException);
      expect((await db.query('SELECT reserved_coefficient FROM inventory_lot')).single['reserved_coefficient'], 0);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_reservation')).single['n'], 0);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_audit')).single['n'], 0);
    });
  });
}
