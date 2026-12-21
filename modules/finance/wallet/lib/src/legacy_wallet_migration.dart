import 'package:ky_money/ky_money.dart';

/// Converts Passenger's v0 local wallet JSON into an exact-money v1 envelope.
///
/// This converter is pure: it never writes storage, changes the legacy map,
/// or guesses a rounding rule. Passenger's legacy wallet used integer IDR
/// amounts. Fractional, non-finite and unsafe floating-point values are
/// rejected rather than rounded.
final class LegacyWalletMigration {
  const LegacyWalletMigration._();

  static const int schemaVersion = 1;
  static const String currencyCode = 'IDR';
  static const int _maxSafeInteger = 9007199254740991;

  static Map<String, Object?> migrate(Map<String, Object?> legacy) {
    _requireKeys(legacy, const {
      'balance', 'autoTopUpEnabled', 'autoTopUpThreshold', 'transactions'
    });
    final balance = _legacyIdr(legacy['balance'], 'balance');
    if (balance.coefficient.isNegative) {
      throw const FormatException('Wallet balance must not be negative.');
    }
    final enabled = legacy['autoTopUpEnabled'];
    if (enabled != null && enabled is! bool) {
      throw const FormatException('autoTopUpEnabled must be a boolean.');
    }
    final threshold = _legacyIdr(
      legacy['autoTopUpThreshold'] ?? 50000,
      'autoTopUpThreshold',
    );
    if (threshold.coefficient.isNegative) {
      throw const FormatException('Auto top-up threshold must not be negative.');
    }
    final rawTransactions = legacy['transactions'];
    if (rawTransactions is! List) {
      throw const FormatException('transactions must be a list.');
    }
    final transactions = <Map<String, Object?>>[];
    for (var index = 0; index < rawTransactions.length; index++) {
      final raw = rawTransactions[index];
      if (raw is! Map) {
        throw FormatException('transactions[$index] must be an object.');
      }
      final item = Map<String, Object?>.from(raw);
      _requireKeys(item, const {'id', 'label', 'amount', 'date', 'type'});
      final id = item['id'];
      final label = item['label'];
      final date = item['date'];
      final type = item['type'];
      if (id is! String || id.trim().isEmpty ||
          label is! String || date is! String || type is! String) {
        throw FormatException('transactions[$index] has invalid required fields.');
      }
      final occurredAt = DateTime.tryParse(date);
      if (occurredAt == null) {
        throw FormatException('transactions[$index].date is invalid.');
      }
      transactions.add({
        'id': id,
        'description': label,
        'amount': _legacyIdr(item['amount'], 'transactions[$index].amount').toJson(),
        'kind': _transactionKind(type),
        'occurredAt': occurredAt.toUtc().toIso8601String(),
      });
    }
    return {
      'schemaVersion': schemaVersion,
      'balance': balance.toJson(),
      'autoTopUpEnabled': enabled ?? false,
      'autoTopUpThreshold': threshold.toJson(),
      'transactions': transactions,
    };
  }

  static Money _legacyIdr(Object? value, String field) {
    late final BigInt units;
    if (value is int) {
      units = BigInt.from(value);
    } else if (value is double) {
      if (!value.isFinite || value.abs() > _maxSafeInteger ||
          value != value.truncateToDouble()) {
        throw FormatException('$field must be a safely represented whole IDR amount.');
      }
      units = BigInt.from(value.toInt());
    } else {
      throw FormatException('$field must be an integer JSON number.');
    }
    return Money.fromMajorUnits(currency: CurrencyCode(currencyCode), units: units);
  }

  static String _transactionKind(String type) => switch (type) {
    'topUp' => 'topUp',
    'rideCharge' => 'purchase',
    'cashback' => 'cashback',
    'refund' => 'refund',
    'reward' => 'reward',
    _ => throw FormatException('Unsupported legacy transaction type: $type'),
  };

  static void _requireKeys(Map<String, Object?> value, Set<String> required) {
    if (!value.keys.toSet().containsAll(required)) {
      final missing = required.difference(value.keys.toSet()).join(', ');
      throw FormatException('Missing required legacy wallet fields: $missing');
    }
  }
}
