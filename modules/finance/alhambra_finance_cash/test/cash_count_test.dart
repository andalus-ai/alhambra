import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final scope = CashScope(tenantId: 'tenant-a', legalEntityId: 'entity-a');
  final idr = CurrencyCode('IDR');

  Money money(int value) => Money.fromMajorUnits(
    currency: idr,
    units: BigInt.from(value),
  );

  test('count calculates exact overage and shortage', () {
    final shortage = CashCount(
      countId: 'count-1',
      scope: scope,
      accountId: 'drawer-1',
      expectedBalance: money(1000),
      countedBalance: money(950),
      accountRevision: 7,
      countedBy: 'operator-1',
      countedAt: DateTime.utc(2026, 1, 1),
      reason: 'End of day',
    );
    expect(shortage.variance, money(-50));

    final overage = CashCount(
      countId: 'count-2',
      scope: scope,
      accountId: 'drawer-1',
      expectedBalance: money(1000),
      countedBalance: money(1050),
      accountRevision: 7,
      countedBy: 'operator-1',
      countedAt: DateTime.utc(2026, 1, 1),
      reason: 'End of day',
    );
    expect(overage.variance, money(50));
  });

  test('rejects negative physical count and cross-currency comparison', () {
    expect(
      () => CashCount(
        countId: 'count-1',
        scope: scope,
        accountId: 'drawer-1',
        expectedBalance: money(100),
        countedBalance: Money.fromMajorUnits(
          currency: CurrencyCode('USD'),
          units: BigInt.from(100),
        ),
        accountRevision: 1,
        countedBy: 'operator-1',
        countedAt: DateTime.utc(2026, 1, 1),
        reason: 'Count',
      ),
      throwsArgumentError,
    );
    expect(
      () => CashCount(
        countId: 'count-2',
        scope: scope,
        accountId: 'drawer-1',
        expectedBalance: money(100),
        countedBalance: money(-1),
        accountRevision: 1,
        countedBy: 'operator-1',
        countedAt: DateTime.utc(2026, 1, 1),
        reason: 'Count',
      ),
      throwsArgumentError,
    );
  });
}
