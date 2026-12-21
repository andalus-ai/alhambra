import 'package:alhambra_finance_wallet/alhambra_finance_wallet.dart';
import 'package:test/test.dart';

void main() {
  Map<String, Object?> legacy({
    Object balance = 245000,
    Object threshold = 50000,
    Object transactionAmount = -32000,
    String date = '2026-12-20T12:00:00.000',
    String type = 'rideCharge',
  }) => {
    'balance': balance,
    'autoTopUpEnabled': true,
    'autoTopUpThreshold': threshold,
    'transactions': [{
      'id': 'ride-1',
      'label': 'Ride charge',
      'amount': transactionAmount,
      'date': date,
      'type': type,
    }],
  };

  test('migrates integer IDR to versioned exact Money', () {
    final result = LegacyWalletMigration.migrate(legacy());
    expect(result['schemaVersion'], 1);
    expect(result['balance'], {'currency': 'IDR', 'coefficient': '245000', 'scale': 0});
    expect(result['autoTopUpEnabled'], isTrue);
    expect(result['autoTopUpThreshold'], {'currency': 'IDR', 'coefficient': '50000', 'scale': 0});
    final transaction = (result['transactions']! as List).single as Map;
    expect(transaction['amount'], {'currency': 'IDR', 'coefficient': '-32000', 'scale': 0});
    expect(transaction['kind'], 'purchase');
    expect(transaction['occurredAt'], '2026-12-20T12:00:00.000Z');
  });

  test('accepts safe whole doubles and rejects fractional values', () {
    expect(LegacyWalletMigration.migrate(legacy(balance: 245000.0))['schemaVersion'], 1);
    expect(() => LegacyWalletMigration.migrate(legacy(balance: 245000.5)), throwsFormatException);
  });

  test('rejects unsafe, non-finite and string amounts', () {
    for (final value in <Object>[9007199254740992.0, double.infinity, double.nan, '245000']) {
      expect(() => LegacyWalletMigration.migrate(legacy(balance: value)), throwsFormatException);
    }
  });

  test('rejects negative balances and unsupported transaction types', () {
    expect(() => LegacyWalletMigration.migrate(legacy(balance: -1)), throwsFormatException);
    expect(() => LegacyWalletMigration.migrate(legacy(type: 'unknown')), throwsFormatException);
  });

  test('rejects malformed dates and transaction amounts', () {
    expect(() => LegacyWalletMigration.migrate(legacy(date: 'not-a-date')), throwsFormatException);
    expect(() => LegacyWalletMigration.migrate(legacy(transactionAmount: 1.25)), throwsFormatException);
  });

  test('does not mutate the legacy input', () {
    final source = legacy();
    final before = Map<String, Object?>.from(source);
    LegacyWalletMigration.migrate(source);
    expect(source, equals(before));
  });
}
