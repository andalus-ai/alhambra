import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final scope = CashScope(tenantId: 'tenant-a', legalEntityId: 'entity-a');
  final idr = CurrencyCode('IDR');

  test('cash account is scoped, exact-currency and revisioned', () {
    final account = CashAccount(
      accountId: 'drawer-1',
      scope: scope,
      code: 'FRONT',
      name: 'Front counter',
      currency: idr,
      kind: CashAccountKind.physicalDrawer,
      createdAt: DateTime.utc(2026, 1, 1),
      revision: 1,
    );

    expect(account.canAcceptMovements, isTrue);
    expect(account.scope, scope);
    expect(account.revision, 1);
  });

  test('closed account requires a closure timestamp', () {
    expect(
      () => CashAccount(
        accountId: 'drawer-1',
        scope: scope,
        code: 'FRONT',
        name: 'Front counter',
        currency: idr,
        kind: CashAccountKind.physicalDrawer,
        status: CashAccountStatus.closed,
        createdAt: DateTime.utc(2026, 1, 1),
        revision: 2,
      ),
      throwsArgumentError,
    );
  });
}
