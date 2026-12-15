import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:test/test.dart';

final class _Ids implements InventoryIdGenerator {
  var value = 0;
  @override
  String nextId(String purpose) => '$purpose-${value++}';
}

final class _Authorization implements InventoryLifecycleAuthorizationPort {
  _Authorization(this.allowed);
  final bool allowed;
  @override
  Future<bool> canChangeLotStatus({
    required InventoryExecutionScope scope,
    required String lotId,
    required InventoryLotStatus targetStatus,
    required String reasonCode,
    String? evidenceReference,
  }) async => allowed;
}

final class _Transactions implements InventoryLifecycleTransactionPort {
  InventoryLotStatusChangeCommand? received;
  @override
  Future<InventoryLotSnapshot> changeStatus({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryLotStatusChangeCommand command,
    required String payloadFingerprint,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) async {
    received = command;
    return InventoryLotSnapshot(
      id: command.lotId,
      productId: 'product-1',
      warehouseId: 'warehouse-1',
      lotCode: 'LOT-1',
      unitCode: 'kg',
      onHandQuantity: InventoryQuantity(coefficient: 1000, scale: 3),
      reservedQuantity: InventoryQuantity(coefficient: 0, scale: 3),
      receivedAt: DateTime.utc(2026),
      status: command.targetStatus,
      revision: command.expectedRevision + 1,
    );
  }
}

void main() {
  final scope = InventoryExecutionScope(
    tenantId: 'tenant-1',
    workspaceId: 'workspace-1',
    principalId: 'operator-1',
    warehouseIds: const {'warehouse-1'},
  );

  test('quality release requires evidence before authorization', () async {
    final transactions = _Transactions();
    final service = InventoryLotLifecycleService(
      authorization: _Authorization(true),
      transactions: transactions,
      ids: _Ids(),
    );
    await expectLater(
      service.changeStatus(
        scope: scope,
        command: InventoryLotStatusChangeCommand(
          idempotencyKey: 'status-1',
          lotId: 'lot-1',
          expectedRevision: 0,
          targetStatus: InventoryLotStatus.released,
          occurredAt: DateTime.utc(2026),
          reasonCode: 'quality_passed',
        ),
      ),
      throwsArgumentError,
    );
    expect(transactions.received, isNull);
  });

  test('denied lifecycle change never reaches persistence', () async {
    final transactions = _Transactions();
    final service = InventoryLotLifecycleService(
      authorization: _Authorization(false),
      transactions: transactions,
      ids: _Ids(),
    );
    await expectLater(
      service.changeStatus(
        scope: scope,
        command: InventoryLotStatusChangeCommand(
          idempotencyKey: 'status-2',
          lotId: 'lot-1',
          expectedRevision: 0,
          targetStatus: InventoryLotStatus.quarantined,
          occurredAt: DateTime.utc(2026),
          reasonCode: 'inspection_required',
        ),
      ),
      throwsStateError,
    );
    expect(transactions.received, isNull);
  });

  test('authorized quality release delegates a typed command', () async {
    final transactions = _Transactions();
    final service = InventoryLotLifecycleService(
      authorization: _Authorization(true),
      transactions: transactions,
      ids: _Ids(),
      clock: () => DateTime.utc(2026, 12, 15),
    );
    final result = await service.changeStatus(
      scope: scope,
      command: InventoryLotStatusChangeCommand(
        idempotencyKey: 'status-3',
        lotId: 'lot-1',
        expectedRevision: 0,
        targetStatus: InventoryLotStatus.released,
        occurredAt: DateTime.utc(2026, 12, 14),
        reasonCode: 'quality_passed',
        sourceReference: 'qa-report-77',
      ),
    );
    expect(result.status, InventoryLotStatus.released);
    expect(result.revision, 1);
    expect(transactions.received?.sourceReference, 'qa-report-77');
  });
}
