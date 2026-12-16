import 'dart:convert';
import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'sqlite_inventory_receiving_store.dart';

/// Persists reservation fulfillment against the original allocated lots.
final class SqliteInventoryReservationFulfillmentStore
    implements InventoryReservationFulfillmentTransactionPort {
  SqliteInventoryReservationFulfillmentStore(this.database);
  final Database database;

  Future<void> initialize() => SqliteInventoryReceivingStore(database).initialize();

  @override
  Future<InventoryLotReservationFulfillment> fulfill({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReservationFulfillmentCommand command,
    required String payloadFingerprint,
    required String fulfillmentId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) => database.transaction((tx) async {
    if (actorId != scope.principalId) throw StateError('Actor outside trusted scope.');
    final sid = scope.persistenceScope;
    final prior = await tx.query('''SELECT fingerprint, fulfillment_id
      FROM inventory_reservation_fulfillment_idempotency
      WHERE scope_id=:scope AND idempotency_key=:key''',
      parameters: {'scope':sid,'key':command.idempotencyKey});
    if (prior.isNotEmpty) {
      if (prior.single['fingerprint'] != payloadFingerprint) {
        throw const InventoryReservationFulfillmentConflict();
      }
      final rows = await tx.query('''SELECT * FROM inventory_reservation_fulfillment
        WHERE scope_id=:scope AND fulfillment_id=:id''',
        parameters:{'scope':sid,'id':prior.single['fulfillment_id']});
      if (rows.isEmpty) throw StateError('Fulfillment replay result missing.');
      final row=rows.single;
      final allocs=await tx.query('''SELECT * FROM inventory_reservation_fulfillment_allocation
        WHERE scope_id=:scope AND fulfillment_id=:id ORDER BY allocation_index''',
        parameters:{'scope':sid,'id':row['fulfillment_id']});
      final res=await tx.query('''SELECT warehouse_id FROM inventory_reservation
        WHERE scope_id=:scope AND reservation_id=:id''',
        parameters:{'scope':sid,'id':row['reservation_id']});
      if(res.isEmpty || !scope.warehouseIds.contains(res.single['warehouse_id'])) {
        throw StateError('Fulfillment outside warehouse scope.');
      }
      return _result(row,allocs);
    }
    final reservations=await tx.query('''SELECT * FROM inventory_reservation
      WHERE scope_id=:scope AND reservation_id=:id''',
      parameters:{'scope':sid,'id':command.reservationId});
    if(reservations.isEmpty) throw const InventoryReservationFulfillmentConflict();
    final reservation=reservations.single;
    if(!scope.warehouseIds.contains(reservation['warehouse_id']) ||
       reservation['state']!='active' ||
       reservation['quantity_scale']!=command.quantity.scale) {
      throw const InventoryReservationFulfillmentConflict();
    }
    final allocations=await tx.query('''SELECT a.lot_id,a.quantity_coefficient,
      a.quantity_scale,COALESCE(SUM(f.quantity_coefficient),0) AS consumed
      FROM inventory_reservation_allocation a
      LEFT JOIN inventory_reservation_fulfillment_allocation f
      ON f.scope_id=a.scope_id AND f.reservation_id=a.reservation_id AND f.lot_id=a.lot_id
      WHERE a.scope_id=:scope AND a.reservation_id=:id
      GROUP BY a.lot_id,a.quantity_coefficient,a.quantity_scale,a.allocation_index
      ORDER BY a.allocation_index''',parameters:{'scope':sid,'id':command.reservationId});
    var left=command.quantity.coefficient;
    final plan=<({String lot,int take,int onHand,int reserved,int revision})>[];
    for(final a in allocations) {
      if(left==0) break;
      final unconsumed=(a['quantity_coefficient'] as int)-(a['consumed'] as int);
      if(unconsumed<=0) continue;
      final lots=await tx.query('''SELECT * FROM inventory_lot
        WHERE scope_id=:scope AND lot_id=:lot''',
        parameters:{'scope':sid,'lot':a['lot_id']});
      if(lots.isEmpty) throw const InventoryReservationFulfillmentConflict();
      final lot=lots.single;
      final expiry=lot['expiry_at'] as String?;
      if(lot['warehouse_id']!=reservation['warehouse_id'] ||
         lot['product_id']!=reservation['product_id'] ||
         lot['unit_code']!=reservation['unit_code'] ||
         lot['quantity_scale']!=command.quantity.scale ||
         lot['status']!='released' ||
         (expiry!=null && DateTime.parse(expiry).toUtc().isBefore(command.occurredAt.toUtc()))) {
        throw const InventoryReservationFulfillmentConflict();
      }
      final take=unconsumed<left?unconsumed:left;
      final onHand=lot['quantity_coefficient'] as int;
      final reserved=lot['reserved_coefficient'] as int;
      if(take>onHand || take>reserved) throw const InventoryReservationFulfillmentConflict();
      plan.add((lot:a['lot_id'] as String,take:take,onHand:onHand,
        reserved:reserved,revision:lot['revision'] as int));
      left-=take;
    }
    if(left!=0) throw const InventoryReservationFulfillmentConflict();
    final occurred=command.occurredAt.toUtc();
    final recorded=recordedAt.toUtc();
    final results=<InventoryLotFulfillmentAllocation>[];
    for(var i=0;i<plan.length;i++) {
      final p=plan[i],after=p.onHand-p.take,reservedAfter=p.reserved-p.take,rev=p.revision+1;
      await tx.execute('''UPDATE inventory_lot SET quantity_coefficient=:onhand,
        reserved_coefficient=:reserved,status=CASE WHEN :onhand=0 THEN 'depleted' ELSE status END,
        revision=revision+1 WHERE scope_id=:scope AND lot_id=:lot AND revision=:revision
        AND quantity_coefficient>=:take AND reserved_coefficient>=:take AND status='released' ''',
        parameters:{'onhand':after,'reserved':reservedAfter,'scope':sid,'lot':p.lot,
          'revision':p.revision,'take':p.take});
      final check=await tx.query('''SELECT quantity_coefficient,reserved_coefficient,revision
        FROM inventory_lot WHERE scope_id=:scope AND lot_id=:lot''',
        parameters:{'scope':sid,'lot':p.lot});
      if(check.isEmpty || check.single['quantity_coefficient']!=after ||
         check.single['reserved_coefficient']!=reservedAfter || check.single['revision']!=rev) {
        throw const InventoryReservationFulfillmentConflict();
      }
      final movement='$fulfillmentId-m$i';
      await tx.execute('''INSERT INTO inventory_stock_movement
        (scope_id,movement_id,lot_id,movement_type,quantity_coefficient,quantity_scale,
         before_coefficient,after_coefficient,reason_code,source_reference,occurred_at,
         recorded_at,lot_revision)
        VALUES(:scope,:movement,:lot,'issue',:quantity,:scale,:before,:after,:reason,
         :source,:occurred,:recorded,:revision)''',
        parameters:{'scope':sid,'movement':movement,'lot':p.lot,'quantity':p.take,
          'scale':command.quantity.scale,'before':p.onHand,'after':after,
          'reason':command.reasonCode,'source':command.sourceReference,
          'occurred':occurred.toIso8601String(),'recorded':recorded.toIso8601String(),
          'revision':rev});
      results.add(InventoryLotFulfillmentAllocation(lotId:p.lot,
        quantity:InventoryQuantity(coefficient:p.take,scale:command.quantity.scale),
        lotRevision:rev,movementId:movement));
    }
    final consumedRows=await tx.query('''SELECT COALESCE(SUM(quantity_coefficient),0) AS total
      FROM inventory_reservation_fulfillment_allocation
      WHERE scope_id=:scope AND reservation_id=:id''',
      parameters:{'scope':sid,'id':command.reservationId});
    final priorConsumed=consumedRows.single['total'] as int;
    final remaining=(reservation['quantity_coefficient'] as int)-priorConsumed-command.quantity.coefficient;
    if(remaining<0) throw const InventoryReservationFulfillmentConflict();
    final complete=remaining==0;
    await tx.execute('''INSERT INTO inventory_reservation_fulfillment
      (scope_id,fulfillment_id,reservation_id,idempotency_key,quantity_coefficient,
       quantity_scale,occurred_at,recorded_at,remaining_coefficient,is_complete)
      VALUES(:scope,:id,:reservation,:key,:quantity,:scale,:occurred,:recorded,:remaining,:complete)''',
      parameters:{'scope':sid,'id':fulfillmentId,'reservation':command.reservationId,
        'key':command.idempotencyKey,'quantity':command.quantity.coefficient,
        'scale':command.quantity.scale,'occurred':occurred.toIso8601String(),
        'recorded':recorded.toIso8601String(),'remaining':remaining,'complete':complete?1:0});
    for(var i=0;i<results.length;i++) {
      final a=results[i];
      await tx.execute('''INSERT INTO inventory_reservation_fulfillment_allocation
        (scope_id,fulfillment_id,allocation_index,reservation_id,lot_id,movement_id,
         quantity_coefficient,quantity_scale,lot_revision)
        VALUES(:scope,:fulfillment,:index,:reservation,:lot,:movement,:quantity,:scale,:revision)''',
        parameters:{'scope':sid,'fulfillment':fulfillmentId,'index':i,
          'reservation':command.reservationId,'lot':a.lotId,'movement':a.movementId,
          'quantity':a.quantity.coefficient,'scale':a.quantity.scale,'revision':a.lotRevision});
    }
    await tx.execute('''INSERT INTO inventory_reservation_fulfillment_idempotency
      (scope_id,idempotency_key,fingerprint,fulfillment_id,created_at)
      VALUES(:scope,:key,:fingerprint,:id,:created)''',
      parameters:{'scope':sid,'key':command.idempotencyKey,'fingerprint':payloadFingerprint,
        'id':fulfillmentId,'created':recorded.toIso8601String()});
    final payload=jsonEncode({'fulfillmentId':fulfillmentId,'reservationId':command.reservationId,
      'quantityCoefficient':command.quantity.coefficient,'quantityScale':command.quantity.scale,
      'remainingCoefficient':remaining,'isComplete':complete,
      'allocations':results.map((a)=>{'lotId':a.lotId,'quantityCoefficient':a.quantity.coefficient,
        'movementId':a.movementId,'lotRevision':a.lotRevision}).toList()});
    await tx.execute('''INSERT INTO inventory_audit
      (audit_id,scope_id,actor_id,action,resource_type,resource_id,aggregate_revision,
       occurred_at,metadata_json)
      VALUES(:audit,:scope,:actor,'inventory.reservation.fulfilled',
       'inventory_reservation',:reservation,1,:recorded,:metadata)''',
      parameters:{'audit':auditId,'scope':sid,'actor':actorId,'reservation':command.reservationId,
        'recorded':recorded.toIso8601String(),'metadata':payload});
    await tx.execute('''INSERT INTO inventory_outbox
      (event_id,scope_id,aggregate_type,aggregate_id,aggregate_revision,event_type,
       schema_version,occurred_at,payload_json)
      VALUES(:event,:scope,'inventory_reservation',:reservation,1,
       'inventory.reservation.fulfilled',1,:recorded,:payload)''',
      parameters:{'event':eventId,'scope':sid,'reservation':command.reservationId,
        'recorded':recorded.toIso8601String(),'payload':payload});
    return InventoryLotReservationFulfillment(id:fulfillmentId,
      reservationId:command.reservationId,idempotencyKey:command.idempotencyKey,
      quantity:command.quantity,allocations:results,occurredAt:occurred,recordedAt:recorded,
      remainingQuantity:InventoryQuantity(coefficient:remaining,scale:command.quantity.scale),
      isComplete:complete);
  });

  InventoryLotReservationFulfillment _result(Map<String,Object?> row,List<Map<String,Object?>> rows) =>
    InventoryLotReservationFulfillment(id:row['fulfillment_id'] as String,
      reservationId:row['reservation_id'] as String,idempotencyKey:row['idempotency_key'] as String,
      quantity:InventoryQuantity(coefficient:row['quantity_coefficient'] as int,scale:row['quantity_scale'] as int),
      allocations:rows.map((a)=>InventoryLotFulfillmentAllocation(
        lotId:a['lot_id'] as String,
        quantity:InventoryQuantity(coefficient:a['quantity_coefficient'] as int,scale:a['quantity_scale'] as int),
        lotRevision:a['lot_revision'] as int,movementId:a['movement_id'] as String)).toList(),
      occurredAt:DateTime.parse(row['occurred_at'] as String),
      recordedAt:DateTime.parse(row['recorded_at'] as String),
      remainingQuantity:InventoryQuantity(coefficient:row['remaining_coefficient'] as int,scale:row['quantity_scale'] as int),
      isComplete:row['is_complete']==1);
}
