import 'dart:convert';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';

import 'sqlite_inventory_receiving_store.dart';

/// Transactional reservation/release adapter over the shared host database.
///
/// Call [initialize] after opening the host-owned connection. It delegates
/// schema lifecycle to the existing receiving adapter so all Inventory tables
/// share one versioned migration and one database transaction boundary.
final class SqliteInventoryReservationStore
    implements InventoryReservationTransactionPort {
  SqliteInventoryReservationStore(this.database);

  final Database database;

  Future<void> initialize() =>
      SqliteInventoryReceivingStore(database).initialize();

  @override
  Future<InventoryLotReservation> reserve({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReservationCommand command,
    required String payloadFingerprint,
    required String reservationId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) =>
      database.transaction((tx) async {
        _assertActorAndWarehouse(scope, actorId, command.warehouseId);
        final scopeId = scope.persistenceScope;
        final prior = await tx.query('''
          SELECT fingerprint, reservation_id
          FROM inventory_reservation_idempotency
          WHERE scope_id = :scope AND operation = 'reserve'
            AND idempotency_key = :key
        ''', parameters: {'scope': scopeId, 'key': command.idempotencyKey});
        if (prior.isNotEmpty) {
          if (prior.single['fingerprint'] != payloadFingerprint) {
            throw const InventoryReservationIdempotencyConflict();
          }
          final existing = await _findReservation(
            tx,
            scopeId,
            prior.single['reservation_id'] as String,
          );
          if (existing == null) {
            throw StateError('Committed reservation idempotency result is missing.');
          }
          return existing;
        }

        final requestedAt = command.requestedAt.toUtc();
        final candidates = await tx.query('''
          SELECT * FROM inventory_lot
          WHERE scope_id = :scope
            AND product_id = :product
            AND warehouse_id = :warehouse
            AND unit_code = :unit
            AND quantity_scale = :scale
            AND status = 'released'
            AND reserved_coefficient < quantity_coefficient
            AND (expiry_at IS NULL OR expiry_at > :requestedAt)
          ORDER BY
            CASE WHEN expiry_at IS NULL THEN 1 ELSE 0 END ASC,
            expiry_at ASC,
            received_at ASC,
            lot_id ASC
        ''', parameters: {
          'scope': scopeId,
          'product': command.productId,
          'warehouse': command.warehouseId,
          'unit': command.unitCode,
          'scale': command.quantity.scale,
          'requestedAt': requestedAt.toIso8601String(),
        });

        var remaining = command.quantity.coefficient;
        final plan = <({Map<String, Object?> lot, int quantity})>[];
        for (final lot in candidates) {
          if (remaining == 0) break;
          final available = (lot['quantity_coefficient'] as int) -
              (lot['reserved_coefficient'] as int);
          if (available <= 0) continue;
          final allocation = available < remaining ? available : remaining;
          plan.add((lot: lot, quantity: allocation));
          remaining -= allocation;
        }
        if (remaining != 0) throw const InventoryInsufficientStock();

        final createdAt = requestedAt.toIso8601String();
        await tx.execute('''
          INSERT INTO inventory_reservation
            (scope_id, reservation_id, idempotency_key, product_id, warehouse_id, unit_code,
             quantity_coefficient, quantity_scale, state, created_at)
          VALUES (:scope, :reservation, :key, :product, :warehouse, :unit,
                  :quantity, :scale, 'active', :created)
        ''', parameters: {
          'scope': scopeId,
          'reservation': reservationId,
          'key': command.idempotencyKey,
          'product': command.productId,
          'warehouse': command.warehouseId,
          'unit': command.unitCode,
          'quantity': command.quantity.coefficient,
          'scale': command.quantity.scale,
          'created': createdAt,
        });

        final allocations = <InventoryLotAllocation>[];
        for (var allocationIndex = 0; allocationIndex < plan.length; allocationIndex++) {
          final item = plan[allocationIndex];
          final lot = item.lot;
          final lotId = lot['lot_id'] as String;
          final oldRevision = lot['revision'] as int;
          final oldReserved = lot['reserved_coefficient'] as int;
          final expectedReserved = oldReserved + item.quantity;
          final nextRevision = oldRevision + 1;
          await tx.execute('''
            UPDATE inventory_lot
            SET reserved_coefficient = reserved_coefficient + :quantity,
                revision = revision + 1
            WHERE scope_id = :scope AND lot_id = :lot
              AND revision = :revision
              AND status = 'released'
              AND quantity_coefficient - reserved_coefficient >= :quantity
              AND (expiry_at IS NULL OR expiry_at > :requestedAt)
          ''', parameters: {
            'quantity': item.quantity,
            'scope': scopeId,
            'lot': lotId,
            'revision': oldRevision,
            'requestedAt': requestedAt.toIso8601String(),
          });
          final confirmed = await tx.query('''
            SELECT reserved_coefficient, revision
            FROM inventory_lot
            WHERE scope_id = :scope AND lot_id = :lot
          ''', parameters: {'scope': scopeId, 'lot': lotId});
          if (confirmed.isEmpty ||
              confirmed.single['revision'] != nextRevision ||
              confirmed.single['reserved_coefficient'] != expectedReserved) {
            throw StateError('Inventory lot changed while reserving stock.');
          }
          final expiryAt = lot['expiry_at'] == null
              ? null
              : DateTime.parse(lot['expiry_at'] as String);
          final quantity = InventoryQuantity(
            coefficient: item.quantity,
            scale: command.quantity.scale,
          );
          allocations.add(InventoryLotAllocation(
            lotId: lotId,
            quantity: quantity,
            lotRevision: nextRevision,
            expiryAt: expiryAt,
          ));
          await tx.execute('''
            INSERT INTO inventory_reservation_allocation
              (scope_id, reservation_id, allocation_index, lot_id, quantity_coefficient,
               quantity_scale, lot_revision, expiry_at)
            VALUES (:scope, :reservation, :index, :lot, :quantity, :scale, :revision, :expiry)
          ''', parameters: {
            'scope': scopeId,
            'reservation': reservationId,
            'index': allocationIndex,
            'lot': lotId,
            'quantity': item.quantity,
            'scale': command.quantity.scale,
            'revision': nextRevision,
            'expiry': lot['expiry_at'],
          });
        }

        await tx.execute('''
          INSERT INTO inventory_reservation_idempotency
            (scope_id, operation, idempotency_key, fingerprint,
             reservation_id, created_at)
          VALUES (:scope, 'reserve', :key, :fingerprint, :reservation, :created)
        ''', parameters: {
          'scope': scopeId,
          'key': command.idempotencyKey,
          'fingerprint': payloadFingerprint,
          'reservation': reservationId,
          'created': recordedAt.toUtc().toIso8601String(),
        });
        await tx.execute('''
          INSERT INTO inventory_audit
            (audit_id, scope_id, actor_id, action, resource_type, resource_id,
             aggregate_revision, occurred_at, metadata_json)
          VALUES (:audit, :scope, :actor, 'inventory.reservation.created',
                  'inventory_reservation', :reservation, 0, :occurred, :metadata)
        ''', parameters: {
          'audit': auditId,
          'scope': scopeId,
          'actor': actorId,
          'reservation': reservationId,
          'occurred': recordedAt.toUtc().toIso8601String(),
          'metadata': _reservationJson(command, allocations),
        });
        await tx.execute('''
          INSERT INTO inventory_outbox
            (event_id, scope_id, aggregate_type, aggregate_id,
             aggregate_revision, event_type, schema_version, occurred_at,
             payload_json)
          VALUES (:event, :scope, 'inventory_reservation', :reservation,
                  0, 'inventory.reservation.created', 1, :occurred, :payload)
        ''', parameters: {
          'event': eventId,
          'scope': scopeId,
          'reservation': reservationId,
          'occurred': recordedAt.toUtc().toIso8601String(),
          'payload': _reservationJson(command, allocations),
        });

        return InventoryLotReservation(
          id: reservationId,
          idempotencyKey: command.idempotencyKey,
          productId: command.productId,
          warehouseId: command.warehouseId,
          unitCode: command.unitCode,
          quantity: command.quantity,
          allocations: allocations,
          createdAt: requestedAt,
        );
      });

  @override
  Future<InventoryLotReservation> release({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReservationReleaseCommand command,
    required String payloadFingerprint,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) =>
      database.transaction((tx) async {
        if (actorId != scope.principalId) {
          throw StateError('Actor is outside the trusted execution scope.');
        }
        final scopeId = scope.persistenceScope;
        final prior = await tx.query('''
          SELECT fingerprint, reservation_id
          FROM inventory_reservation_idempotency
          WHERE scope_id = :scope AND operation = 'release'
            AND idempotency_key = :key
        ''', parameters: {'scope': scopeId, 'key': command.idempotencyKey});
        if (prior.isNotEmpty) {
          if (prior.single['fingerprint'] != payloadFingerprint) {
            throw const InventoryReservationIdempotencyConflict();
          }
          final existing = await _findReservation(
            tx,
            scopeId,
            prior.single['reservation_id'] as String,
          );
          if (existing == null) {
            throw StateError('Committed release idempotency result is missing.');
          }
          return existing;
        }

        final reservation = await _findReservation(
          tx,
          scopeId,
          command.reservationId,
        );
        if (reservation == null) {
          throw const InventoryReservationNotFound();
        }
        if (!scope.warehouseIds.contains(reservation.warehouseId)) {
          throw StateError('Reservation is outside the trusted warehouse scope.');
        }
        if (reservation.status != InventoryLotReservationStatus.active) {
          throw const InventoryReservationStateConflict();
        }

        for (final allocation in reservation.allocations) {
          final consumedRows = await tx.query('''
            SELECT COALESCE(SUM(quantity_coefficient), 0) AS consumed
            FROM inventory_reservation_fulfillment_allocation
            WHERE scope_id = :scope AND reservation_id = :reservation AND lot_id = :lot
          ''', parameters: {'scope': scopeId, 'reservation': reservation.id, 'lot': allocation.lotId});
          final consumed = consumedRows.single['consumed'] as int;
          final remaining = allocation.quantity.coefficient - consumed;
          if (remaining < 0) throw StateError('Fulfillment exceeds reservation allocation.');
          if (remaining == 0) continue;
          final before = await tx.query('''
            SELECT reserved_coefficient, revision FROM inventory_lot
            WHERE scope_id = :scope AND lot_id = :lot
          ''', parameters: {'scope': scopeId, 'lot': allocation.lotId});
          if (before.isEmpty || (before.single['reserved_coefficient'] as int) < remaining) {
            throw StateError('Inventory lot reservation balance is inconsistent.');
          }
          final revision = before.single['revision'] as int;
          final expectedReserved = (before.single['reserved_coefficient'] as int) - remaining;
          await tx.execute('''
            UPDATE inventory_lot SET reserved_coefficient = reserved_coefficient - :quantity,
              revision = revision + 1
            WHERE scope_id = :scope AND lot_id = :lot AND revision = :revision
              AND reserved_coefficient >= :quantity
          ''', parameters: {'quantity': remaining, 'scope': scopeId,
            'lot': allocation.lotId, 'revision': revision});
          final after = await tx.query('''
            SELECT reserved_coefficient, revision FROM inventory_lot
            WHERE scope_id = :scope AND lot_id = :lot
          ''', parameters: {'scope': scopeId, 'lot': allocation.lotId});
          if (after.isEmpty || after.single['revision'] != revision + 1 ||
              after.single['reserved_coefficient'] != expectedReserved) {
            throw StateError('Inventory lot changed while releasing reservation.');
          }
        }

        final releasedAt = command.occurredAt.toUtc();
        final recorded = recordedAt.toUtc();
        await tx.execute('''
          UPDATE inventory_reservation
          SET state = 'released', released_at = :released, release_reason = :reason
          WHERE scope_id = :scope AND reservation_id = :reservation AND state = 'active'
        ''', parameters: {
          'released': releasedAt.toIso8601String(),
          'reason': command.reasonCode,
          'scope': scopeId,
          'reservation': command.reservationId,
        });
        await tx.execute('''
          INSERT INTO inventory_reservation_idempotency
            (scope_id, operation, idempotency_key, fingerprint,
             reservation_id, created_at)
          VALUES (:scope, 'release', :key, :fingerprint, :reservation, :created)
        ''', parameters: {
          'scope': scopeId,
          'key': command.idempotencyKey,
          'fingerprint': payloadFingerprint,
          'reservation': command.reservationId,
          'created': recorded.toIso8601String(),
        });
        final payload = _releaseJson(reservation, releasedAt, recorded, command.reasonCode);
        await tx.execute('''
          INSERT INTO inventory_audit
            (audit_id, scope_id, actor_id, action, resource_type, resource_id,
             aggregate_revision, occurred_at, metadata_json)
          VALUES (:audit, :scope, :actor, 'inventory.reservation.released',
                  'inventory_reservation', :reservation, 1, :occurred, :metadata)
        ''', parameters: {
          'audit': auditId,
          'scope': scopeId,
          'actor': actorId,
          'reservation': command.reservationId,
          'occurred': recorded.toIso8601String(),
          'metadata': payload,
        });
        await tx.execute('''
          INSERT INTO inventory_outbox
            (event_id, scope_id, aggregate_type, aggregate_id,
             aggregate_revision, event_type, schema_version, occurred_at,
             payload_json)
          VALUES (:event, :scope, 'inventory_reservation', :reservation,
                  1, 'inventory.reservation.released', 1, :occurred, :payload)
        ''', parameters: {
          'event': eventId,
          'scope': scopeId,
          'reservation': command.reservationId,
          'occurred': recorded.toIso8601String(),
          'payload': payload,
        });
        return InventoryLotReservation(
          id: reservation.id,
          idempotencyKey: reservation.idempotencyKey,
          productId: reservation.productId,
          warehouseId: reservation.warehouseId,
          unitCode: reservation.unitCode,
          quantity: reservation.quantity,
          allocations: reservation.allocations,
          createdAt: reservation.createdAt,
          status: InventoryLotReservationStatus.released,
          releasedAt: releasedAt,
          releaseReason: command.reasonCode,
        );
      });

  Future<InventoryLotReservation?> _findReservation(
    DatabaseTransaction tx,
    String scopeId,
    String reservationId,
  ) async {
    final rows = await tx.query('''
      SELECT * FROM inventory_reservation
      WHERE scope_id = :scope AND reservation_id = :reservation
    ''', parameters: {'scope': scopeId, 'reservation': reservationId});
    if (rows.isEmpty) return null;
    final row = rows.single;
    final allocationRows = await tx.query('''
      SELECT * FROM inventory_reservation_allocation
      WHERE scope_id = :scope AND reservation_id = :reservation
      ORDER BY allocation_index ASC
    ''', parameters: {'scope': scopeId, 'reservation': reservationId});
    final allocations = allocationRows.map((allocation) {
      final expiry = allocation['expiry_at'] as String?;
      return InventoryLotAllocation(
        lotId: allocation['lot_id'] as String,
        quantity: InventoryQuantity(
          coefficient: allocation['quantity_coefficient'] as int,
          scale: allocation['quantity_scale'] as int,
        ),
        lotRevision: allocation['lot_revision'] as int,
        expiryAt: expiry == null ? null : DateTime.parse(expiry),
      );
    }).toList();
    // A complete fulfillment is the authoritative terminal state. Keep
    // the legacy reservation row's stored state unchanged for schema-v5
    // compatibility; project the lifecycle from the fulfillment ledger.
    final completedRows = await tx.query('''
      SELECT recorded_at
      FROM inventory_reservation_fulfillment
      WHERE scope_id = :scope AND reservation_id = :reservation
        AND is_complete = 1
      ORDER BY recorded_at DESC
      LIMIT 1
    ''', parameters: {'scope': scopeId, 'reservation': reservationId});
    final fulfilledAt = completedRows.isEmpty
        ? null
        : DateTime.parse(completedRows.single['recorded_at'] as String);
    final releasedAt = row['released_at'] as String?;
    final status = row['state'] == 'released'
        ? InventoryLotReservationStatus.released
        : fulfilledAt != null
            ? InventoryLotReservationStatus.fulfilled
            : InventoryLotReservationStatus.active;
    return InventoryLotReservation(
      id: row['reservation_id'] as String,
      idempotencyKey: row['idempotency_key'] as String,
      productId: row['product_id'] as String,
      warehouseId: row['warehouse_id'] as String,
      unitCode: row['unit_code'] as String,
      quantity: InventoryQuantity(
        coefficient: row['quantity_coefficient'] as int,
        scale: row['quantity_scale'] as int,
      ),
      allocations: allocations,
      createdAt: DateTime.parse(row['created_at'] as String),
      status: status,
      fulfilledAt: status == InventoryLotReservationStatus.fulfilled ? fulfilledAt : null,
      releasedAt: releasedAt == null ? null : DateTime.parse(releasedAt),
      releaseReason: row['release_reason'] as String?,
    );
  }

  static String _reservationJson(
    InventoryLotReservationCommand command,
    List<InventoryLotAllocation> allocations,
  ) =>
      _json({
        'productId': command.productId,
        'warehouseId': command.warehouseId,
        'unitCode': command.unitCode,
        'quantityCoefficient': command.quantity.coefficient,
        'quantityScale': command.quantity.scale,
        'allocations': allocations
            .map((a) => {
                  'lotId': a.lotId,
                  'quantityCoefficient': a.quantity.coefficient,
                  'quantityScale': a.quantity.scale,
                  'lotRevision': a.lotRevision,
                })
            .toList(),
      });

  static String _releaseJson(
    InventoryLotReservation reservation,
    DateTime releasedAt,
    DateTime recordedAt,
    String? reason,
  ) =>
      _json({
        'reservationId': reservation.id,
        'releasedAt': releasedAt.toIso8601String(),
        'recordedAt': recordedAt.toIso8601String(),
        'reasonCode': reason,
      });

  static String _json(Object value) => jsonEncode(value);

  static void _assertActorAndWarehouse(
    InventoryExecutionScope scope,
    String actorId,
    String warehouseId,
  ) {
    if (actorId != scope.principalId ||
        !scope.warehouseIds.contains(warehouseId)) {
      throw StateError('Reservation is outside the trusted execution scope.');
    }
  }
}
