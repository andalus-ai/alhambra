import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:test/test.dart';

final class _Ids implements InventoryIdGenerator {
  var _next = 0;
  @override
  String nextId(String purpose) => '$purpose-${_next++}';
}

final class _Authorization implements InventoryReservationAuthorizationPort {
  bool allow = true;
  int reserveChecks = 0;
  int releaseChecks = 0;

  @override
  Future<bool> canReserve({
    required InventoryExecutionScope scope,
    required String productId,
    required String warehouseId,
  }) async {
    reserveChecks++;
    return allow;
  }

  @override
  Future<bool> canRelease({
    required InventoryExecutionScope scope,
    required String reservationId,
  }) async {
    releaseChecks++;
    return allow;
  }
}

final class _Transactions implements InventoryReservationTransactionPort {
  int reserveCalls = 0;
  int releaseCalls = 0;
  String? fingerprint;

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
  }) async {
    reserveCalls++;
    fingerprint = payloadFingerprint;
    return InventoryLotReservation(
      id: reservationId,
      idempotencyKey: command.idempotencyKey,
      productId: command.productId,
      warehouseId: command.warehouseId,
      unitCode: command.unitCode,
      quantity: command.quantity,
      allocations: [
        InventoryLotAllocation(
          lotId: 'lot-1',
          quantity: command.quantity,
          lotRevision: 1,
        ),
      ],
      createdAt: command.requestedAt,
    );
  }

  @override
  Future<InventoryLotReservation> release({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotReservationReleaseCommand command,
    required String payloadFingerprint,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) async {
    releaseCalls++;
    return InventoryLotReservation(
      id: command.reservationId,
      idempotencyKey: 'reserve-1',
      productId: 'product-1',
      warehouseId: 'warehouse-1',
      unitCode: 'kg',
      quantity: InventoryQuantity(coefficient: 500, scale: 3),
      allocations: [
        InventoryLotAllocation(
          lotId: 'lot-1',
          quantity: InventoryQuantity(coefficient: 500, scale: 3),
          lotRevision: 1,
        ),
      ],
      createdAt: DateTime.utc(2026, 12, 15),
      status: InventoryLotReservationStatus.released,
      releasedAt: recordedAt,
    );
  }
}

InventoryExecutionScope _scope({Set<String> warehouses = const {'warehouse-1'}}) =>
    InventoryExecutionScope(
      tenantId: 'tenant-a',
      workspaceId: 'workspace-1',
      principalId: 'operator-1',
      warehouseIds: warehouses,
    );

InventoryLotReservationCommand _command() => InventoryLotReservationCommand(
      idempotencyKey: 'reserve-1',
      productId: 'product-1',
      warehouseId: 'warehouse-1',
      unitCode: 'kg',
      quantity: InventoryQuantity(coefficient: 500, scale: 3),
      requestedAt: DateTime.utc(2026, 12, 15),
    );

void main() {
  group('InventoryReservationService', () {
    late _Authorization authorization;
    late _Transactions transactions;
    late InventoryReservationService service;

    setUp(() {
      authorization = _Authorization();
      transactions = _Transactions();
      service = InventoryReservationService(
        authorization: authorization,
        transactions: transactions,
        ids: _Ids(),
        clock: () => DateTime.utc(2026, 12, 15, 10),
      );
    });

    test('authorizes the product and warehouse before atomic reservation', () async {
      final result = await service.reserve(scope: _scope(), command: _command());
      expect(result.id, 'inventory-reservation-0');
      expect(result.idempotencyKey, 'reserve-1');
      expect(authorization.reserveChecks, 1);
      expect(transactions.reserveCalls, 1);
      expect(transactions.fingerprint, startsWith('sha256:v1:'));
    });

    test('denied reservation never reaches the transaction port', () async {
      authorization.allow = false;
      await expectLater(
        service.reserve(scope: _scope(), command: _command()),
        throwsA(isA<StateError>()),
      );
      expect(transactions.reserveCalls, 0);
    });

    test('warehouse outside trusted scope is rejected before authorization', () async {
      await expectLater(
        service.reserve(
          scope: _scope(warehouses: const {'warehouse-2'}),
          command: _command(),
        ),
        throwsA(isA<StateError>()),
      );
      expect(authorization.reserveChecks, 0);
      expect(transactions.reserveCalls, 0);
    });

    test('release is separately authorized before transaction', () async {
      final command = InventoryLotReservationReleaseCommand(
        idempotencyKey: 'release-1',
        reservationId: 'reservation-1',
        occurredAt: DateTime.utc(2026, 12, 15, 11),
      );
      final result = await service.release(scope: _scope(), command: command);
      expect(result.status, InventoryLotReservationStatus.released);
      expect(authorization.releaseChecks, 1);
      expect(transactions.releaseCalls, 1);
    });
  });
}
