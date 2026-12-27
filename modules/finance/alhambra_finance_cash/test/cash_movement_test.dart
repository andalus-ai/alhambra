import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final scope = CashScope(tenantId: 'tenant-a', legalEntityId: 'entity-a');
  final idr = CurrencyCode('IDR');
  final source = CashSourceReference(
    system: 'pos',
    type: 'shift-close',
    id: 'close-100',
    version: 1,
  );

  CashMovement movement({
    CashMovementKind kind = CashMovementKind.receipt,
    String? from,
    String? to = 'drawer-1',
    CashAdjustmentDirection? direction,
  }) => CashMovement(
    movementId: 'movement-1',
    scope: scope,
    kind: kind,
    amount: Money.fromMajorUnits(currency: idr, units: BigInt.from(100)),
    fromAccountId: from,
    toAccountId: to,
    adjustmentDirection: direction,
    source: source,
    idempotencyKey: 'pos:shift-close:close-100:v1',
    actorId: 'operator-1',
    reason: 'Close reconciliation',
    occurredAt: DateTime.utc(2026, 1, 1, 10),
    recordedAt: DateTime.utc(2026, 1, 1, 10, 1),
  );

  test('opening balance and receipt increase only the destination account', () {
    final opening = movement(kind: CashMovementKind.openingBalance);
    expect(opening.affectedAccountIds, {'drawer-1'});
    final result = movement();
    expect(result.affectedAccountIds, {'drawer-1'});
    expect(result.amount.coefficient, BigInt.from(100));
  });

  test('transfer affects two distinct accounts', () {
    final result = movement(
      kind: CashMovementKind.transfer,
      from: 'drawer-1',
      to: 'safe-1',
    );
    expect(result.affectedAccountIds, {'drawer-1', 'safe-1'});
  });

  test('rejects invalid transfer and negative amount', () {
    expect(
      () => movement(
        kind: CashMovementKind.transfer,
        from: 'drawer-1',
        to: 'drawer-1',
      ),
      throwsArgumentError,
    );
    expect(
      () => CashMovement(
        movementId: 'bad',
        scope: scope,
        kind: CashMovementKind.receipt,
        amount: Money.fromMajorUnits(currency: idr, units: BigInt.from(-1)),
        toAccountId: 'drawer-1',
        source: source,
        idempotencyKey: 'bad',
        actorId: 'operator-1',
        reason: 'invalid',
        occurredAt: DateTime.utc(2026, 1, 1),
        recordedAt: DateTime.utc(2026, 1, 1),
      ),
      throwsArgumentError,
    );
  });

  test('adjustment direction is explicit', () {
    expect(
      () => movement(
        kind: CashMovementKind.adjustment,
        direction: CashAdjustmentDirection.decrease,
      ),
      throwsArgumentError,
    );
    expect(
      movement(
        kind: CashMovementKind.adjustment,
        direction: CashAdjustmentDirection.increase,
      ).kind,
      CashMovementKind.adjustment,
    );
  });
}
