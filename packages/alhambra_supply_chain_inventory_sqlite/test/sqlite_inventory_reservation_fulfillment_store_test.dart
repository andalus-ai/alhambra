import 'dart:io';
import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:alhambra_supply_chain_inventory_sqlite/alhambra_supply_chain_inventory_sqlite.dart';
import 'package:test/test.dart';

void main() {
  group('SqliteInventoryReservationFulfillmentStore', () {
    late Directory directory;
    late Sqlite3Database db;
    late SqliteInventoryReservationStore reservations;
    late SqliteInventoryReservationFulfillmentStore fulfillments;
    final scope=InventoryExecutionScope(tenantId:'tenant-a',workspaceId:'workspace-1',
      principalId:'operator-1',warehouseIds:const {'warehouse-1'});
    setUp(() async {
      directory=await Directory.systemTemp.createTemp('inventory-fulfillment-');
      db=Sqlite3Database('${directory.path}/inventory.db');
      await db.open();
      reservations=SqliteInventoryReservationStore(db);
      fulfillments=SqliteInventoryReservationFulfillmentStore(db);
      await fulfillments.initialize();
      await db.execute('''INSERT INTO inventory_lot
        (scope_id,lot_id,product_id,warehouse_id,lot_code,unit_code,
         quantity_coefficient,quantity_scale,reserved_coefficient,received_at,
         status,revision)
        VALUES(:scope,'lot-1','product-1','warehouse-1','LOT-1','kg',
         10000,3,0,'2026-12-01T00:00:00.000Z','released',0)''',
        parameters:{'scope':scope.persistenceScope});
    });
    tearDown(() async { await db.close(); await directory.delete(recursive:true); });

    Future<InventoryLotReservation> reserve() => reservations.reserve(
      scope:scope,actorId:'operator-1',
      command:InventoryLotReservationCommand(idempotencyKey:'reserve-1',
        productId:'product-1',warehouseId:'warehouse-1',unitCode:'kg',
        quantity:InventoryQuantity(coefficient:5000,scale:3),
        requestedAt:DateTime.utc(2026,12,16)),
      payloadFingerprint:'sha256:v1:reserve',reservationId:'reservation-1',
      auditId:'audit-reserve',eventId:'event-reserve',
      recordedAt:DateTime.utc(2026,12,16,1));

    Future<InventoryLotReservationFulfillment> fulfill({
      String key='fulfill-1',int quantity=2000,String fingerprint='sha256:v1:fulfill',
      String id='fulfillment-1',String audit='audit-fulfill',String event='event-fulfill'}) =>
      fulfillments.fulfill(scope:scope,actorId:'operator-1',
        command:InventoryLotReservationFulfillmentCommand(idempotencyKey:key,
          reservationId:'reservation-1',
          quantity:InventoryQuantity(coefficient:quantity,scale:3),
          occurredAt:DateTime.utc(2026,12,16,2),reasonCode:'order-picked',
          sourceReference:'order-line-1'),
        payloadFingerprint:fingerprint,fulfillmentId:id,auditId:audit,eventId:event,
        recordedAt:DateTime.utc(2026,12,16,2,1));

    test('partial fulfillment consumes reserved quantity and appends issue movement',() async {
      await reserve();
      final result=await fulfill();
      expect(result.quantity.coefficient,2000);
      expect(result.remainingQuantity.coefficient,3000);
      expect(result.isComplete,false);
      final lot=(await db.query("SELECT * FROM inventory_lot WHERE lot_id='lot-1'")).single;
      expect(lot['quantity_coefficient'],8000);
      expect(lot['reserved_coefficient'],3000);
      expect((await db.query("SELECT movement_type FROM inventory_stock_movement")).single['movement_type'],'issue');
      expect((await db.query("SELECT COUNT(*) AS n FROM inventory_outbox")).single['n'],2);
    });

    test('same-key replay returns the original fulfillment without duplicate effects',() async {
      await reserve();
      final first=await fulfill();
      final replay=await fulfill(id:'unused',audit:'unused-audit',event:'unused-event');
      expect(replay.id,first.id);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_reservation_fulfillment')).single['n'],1);
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_stock_movement')).single['n'],1);
    });

    test('over-fulfillment is rejected without changing stock',() async {
      await reserve();
      await fulfill();
      await expectLater(fulfill(key:'fulfill-2',quantity:4000,id:'fulfillment-2',
        audit:'audit-2',event:'event-2'),throwsA(isA<InventoryReservationFulfillmentConflict>()));
      expect((await db.query("SELECT quantity_coefficient FROM inventory_lot")).single['quantity_coefficient'],8000);
    });

    test('complete fulfillment is projected as terminal and cannot be released',() async {
      await reserve();
      final result=await fulfill(quantity:5000);
      expect(result.isComplete,true);
      final replay=await reserve();
      expect(replay.status,InventoryLotReservationStatus.fulfilled);
      expect(replay.fulfilledAt,isNotNull);
      await expectLater(
        reservations.release(scope:scope,actorId:'operator-1',
          command:InventoryLotReservationReleaseCommand(
            idempotencyKey:'release-completed',reservationId:'reservation-1',
            occurredAt:DateTime.utc(2026,12,16,3),reasonCode:'cancelled'),
          payloadFingerprint:'sha256:v1:release-completed',auditId:'audit-release-completed',
          eventId:'event-release-completed',recordedAt:DateTime.utc(2026,12,16,3,1)),
        throwsA(isA<InventoryReservationStateConflict>()),
      );
      expect((await db.query('SELECT COUNT(*) AS n FROM inventory_reservation_idempotency WHERE operation = \'release\'')).single['n'],0);
      expect((await db.query('SELECT reserved_coefficient FROM inventory_lot')).single['reserved_coefficient'],0);
    });

    test('releasing after partial fulfillment releases only the remainder',() async {
      final reservation=await reserve();
      await fulfill();
      await reservations.release(scope:scope,actorId:'operator-1',
        command:InventoryLotReservationReleaseCommand(idempotencyKey:'release-1',
          reservationId:reservation.id,occurredAt:DateTime.utc(2026,12,16,3),
          reasonCode:'cancelled'),
        payloadFingerprint:'sha256:v1:release',auditId:'audit-release',
        eventId:'event-release',recordedAt:DateTime.utc(2026,12,16,3,1));
      final lot=(await db.query("SELECT quantity_coefficient,reserved_coefficient FROM inventory_lot")).single;
      expect(lot['quantity_coefficient'],8000);
      expect(lot['reserved_coefficient'],0);
    });
  });
}
