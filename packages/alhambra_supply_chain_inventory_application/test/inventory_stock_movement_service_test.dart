import 'package:alhambra_supply_chain_inventory_application/alhambra_supply_chain_inventory_application.dart';
import 'package:alhambra_supply_chain_inventory_domain/alhambra_supply_chain_inventory_domain.dart';
import 'package:test/test.dart';

final class _Ids implements InventoryIdGenerator {
  var value = 0;
  @override
  String nextId(String purpose) => '$purpose-${value++}';
}

final class _Authorization implements InventoryStockMovementAuthorizationPort {
  _Authorization(this.allowed);
  final bool allowed;
  @override
  Future<bool> canMoveStock({
    required InventoryExecutionScope scope,
    required String lotId,
    required InventoryStockMovementType type,
    required String reasonCode,
    required String sourceReference,
  }) async => allowed;
}

final class _Transactions implements InventoryStockMovementTransactionPort {
  InventoryStockMovementCommand? received;
  @override
  Future<InventoryStockMovement> recordMovement({
    required InventoryExecutionScope scope,
    required String actorId,
    required InventoryStockMovementCommand command,
    required String payloadFingerprint,
    required String movementId,
    required String auditId,
    required String eventId,
    required DateTime recordedAt,
  }) async {
    received = command;
    return InventoryStockMovement(
      id: movementId,
      lotId: command.lotId,
      type: command.type,
      quantity: command.quantity,
      beforeQuantity: InventoryQuantity(coefficient: 1000, scale: 3),
      afterQuantity: InventoryQuantity(coefficient: 750, scale: 3),
      reasonCode: command.reasonCode,
      sourceReference: command.sourceReference,
      occurredAt: command.occurredAt,
      recordedAt: recordedAt,
      lotRevision: command.expectedRevision + 1,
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

  InventoryStockMovementCommand command() => InventoryStockMovementCommand(
        idempotencyKey: 'movement-1',
        lotId: 'lot-1',
        expectedRevision: 0,
        type: InventoryStockMovementType.issue,
        quantity: InventoryQuantity(coefficient: 250, scale: 3),
        occurredAt: DateTime.utc(2026, 12, 16),
        reasonCode: 'order_fulfillment',
        sourceReference: 'order-line-9',
      );

  test('denied movement never reaches persistence', () async {
    final tx = _Transactions();
    final service = InventoryStockMovementService(
      authorization: _Authorization(false),
      transactions: tx,
      ids: _Ids(),
    );
    await expectLater(
      service.record(scope: scope, command: command()),
      throwsStateError,
    );
    expect(tx.received, isNull);
  });

  test('authorized movement delegates exact typed quantity and reference', () async {
    final tx = _Transactions();
    final service = InventoryStockMovementService(
      authorization: _Authorization(true),
      transactions: tx,
      ids: _Ids(),
      clock: () => DateTime.utc(2026, 12, 16, 1),
    );
    final result = await service.record(scope: scope, command: command());
    expect(result.type, InventoryStockMovementType.issue);
    expect(result.beforeQuantity.coefficient, 1000);
    expect(result.afterQuantity.coefficient, 750);
    expect(tx.received?.sourceReference, 'order-line-9');
  });

  test('movement command rejects zero quantity and missing reference', () {
    expect(
      () => InventoryStockMovementCommand(
        idempotencyKey: 'x',
        lotId: 'lot-1',
        expectedRevision: 0,
        type: InventoryStockMovementType.waste,
        quantity: InventoryQuantity(coefficient: 0, scale: 3),
        occurredAt: DateTime.utc(2026),
        reasonCode: 'waste',
        sourceReference: 'waste-record-1',
      ),
      throwsArgumentError,
    );
    expect(
      () => InventoryStockMovementCommand(
        idempotencyKey: 'x',
        lotId: 'lot-1',
        expectedRevision: 0,
        type: InventoryStockMovementType.waste,
        quantity: InventoryQuantity(coefficient: 1, scale: 3),
        occurredAt: DateTime.utc(2026),
        reasonCode: 'waste',
        sourceReference: ' ',
      ),
      throwsArgumentError,
    );
  });
}
