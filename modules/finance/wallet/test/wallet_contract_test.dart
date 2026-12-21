import 'package:alhambra_finance_wallet/alhambra_finance_wallet.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final idr = CurrencyCode('IDR');

  test('snapshot keeps an immutable transaction collection', () {
    final transactions = <WalletTransaction>[
      WalletTransaction(
        id: 'tx-1',
        amount: Money.fromMajorUnits(currency: idr, units: BigInt.from(25000)),
        kind: WalletTransactionKind.topUp,
        occurredAt: DateTime.utc(2026, 12, 21),
      ),
    ];
    final snapshot = WalletAccountSnapshot(
      accountId: 'wallet-1',
      ownerId: 'owner-1',
      balance: Money.fromMajorUnits(currency: idr, units: BigInt.from(25000)),
      asOf: DateTime.utc(2026, 12, 21),
      recentTransactions: transactions,
    );

    transactions.clear();
    expect(snapshot.recentTransactions, hasLength(1));
    expect(
      () => snapshot.recentTransactions.clear(),
      throwsUnsupportedError,
    );
  });

  test('rejects negative balances and mixed transaction currencies', () {
    expect(
      () => WalletAccountSnapshot(
        accountId: 'wallet-1',
        ownerId: 'owner-1',
        balance: Money.fromMajorUnits(currency: idr, units: BigInt.from(-1)),
        asOf: DateTime.utc(2026),
      ),
      throwsArgumentError,
    );

    expect(
      () => WalletAccountSnapshot(
        accountId: 'wallet-1',
        ownerId: 'owner-1',
        balance: Money.zero(idr),
        asOf: DateTime.utc(2026),
        recentTransactions: [
          WalletTransaction(
            id: 'tx-usd',
            amount: Money.fromMajorUnits(
              currency: CurrencyCode('USD'),
              units: BigInt.one,
            ),
            kind: WalletTransactionKind.reward,
            occurredAt: DateTime.utc(2026),
          ),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('transaction sign communicates credit and debit', () {
    final credit = WalletTransaction(
      id: 'credit',
      amount: Money.fromMajorUnits(currency: idr, units: BigInt.from(100)),
      kind: WalletTransactionKind.cashback,
      occurredAt: DateTime.utc(2026),
    );
    final debit = WalletTransaction(
      id: 'debit',
      amount: Money.fromMajorUnits(currency: idr, units: BigInt.from(-50)),
      kind: WalletTransactionKind.purchase,
      occurredAt: DateTime.utc(2026),
    );

    expect(credit.isCredit, isTrue);
    expect(credit.isDebit, isFalse);
    expect(debit.isDebit, isTrue);
    expect(debit.isCredit, isFalse);
  });
}
