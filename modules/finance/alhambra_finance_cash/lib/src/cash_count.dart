import 'package:ky_money/ky_money.dart';

import 'cash_scope.dart';

/// Immutable physical count captured against one consistent account revision.
final class CashCount {
  CashCount({
    required this.countId,
    required this.scope,
    required this.accountId,
    required this.expectedBalance,
    required this.countedBalance,
    required this.accountRevision,
    required this.countedBy,
    required DateTime countedAt,
    required this.reason,
  }) : countedAt = countedAt.toUtc() {
    _required(countId, 'countId');
    _required(accountId, 'accountId');
    _required(countedBy, 'countedBy');
    _required(reason, 'reason');
    if (accountRevision < 1) {
      throw ArgumentError.value(
        accountRevision,
        'accountRevision',
        'Must be positive.',
      );
    }
    if (expectedBalance.currency != countedBalance.currency) {
      throw ArgumentError('Expected and counted balances must share currency.');
    }
    if (expectedBalance.coefficient.isNegative ||
        countedBalance.coefficient.isNegative) {
      throw ArgumentError('Physical cash balances cannot be negative.');
    }
  }

  static const int schemaVersion = 1;

  final String countId;
  final CashScope scope;
  final String accountId;
  final Money expectedBalance;
  final Money countedBalance;
  final int accountRevision;
  final String countedBy;
  final DateTime countedAt;
  final String reason;

  /// Positive means overage; negative means shortage.
  Money get variance => countedBalance.subtract(expectedBalance);
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
