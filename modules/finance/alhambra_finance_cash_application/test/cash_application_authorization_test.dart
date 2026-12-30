import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';
import 'package:alhambra_finance_cash_application/alhambra_finance_cash_application.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  test('authorization denial prevents entry into the unit of work', () async {
    final unitOfWork = _FailIfInvokedUnitOfWork();
    final service = CashApplicationService(
      unitOfWork: unitOfWork,
      contextProvider: _ContextProvider(),
      accessPolicy: _DenyPolicy(),
      clock: const _FixedClock(),
    );

    await expectLater(
      service.createAccount(
        account: CashAccount(
          accountId: 'drawer-1',
          scope: CashScope(tenantId: 'tenant-a', legalEntityId: 'entity-a'),
          code: 'DRAWER',
          name: 'Front drawer',
          currency: CurrencyCode('IDR'),
          kind: CashAccountKind.physicalDrawer,
          createdAt: DateTime.utc(2026),
          revision: 1,
        ),
        reason: 'Initial setup',
      ),
      throwsA(isA<CashApplicationException>()),
    );
    expect(unitOfWork.invoked, isFalse);
  });
}

final class _ContextProvider implements CashExecutionContextProvider {
  @override
  Future<CashExecutionContext> resolve() async => CashExecutionContext(
    scope: CashScope(tenantId: 'tenant-a', legalEntityId: 'entity-a'),
    actorId: 'actor-a',
    correlationId: 'request-1',
  );
}

final class _DenyPolicy implements CashAccessPolicy {
  @override
  Future<void> authorize({
    required CashExecutionContext context,
    required CashPermission permission,
    String? resourceId,
  }) async {
    throw const CashApplicationException('Denied.');
  }
}

final class _FixedClock implements CashClock {
  const _FixedClock();

  @override
  DateTime now() => DateTime.utc(2026);
}

final class _FailIfInvokedUnitOfWork implements CashUnitOfWork {
  bool invoked = false;

  @override
  Future<T> runInTransaction<T>(
    Future<T> Function(CashTransaction transaction) action,
  ) async {
    invoked = true;
    throw StateError('Unit of work must not run after authorization denial.');
  }
}
