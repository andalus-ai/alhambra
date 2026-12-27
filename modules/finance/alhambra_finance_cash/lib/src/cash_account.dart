import 'package:ky_money/ky_money.dart';

import 'cash_scope.dart';

enum CashAccountKind {
  physicalDrawer,
  pettyCashFund,
  bankAccount,
  cashClearing,
}

enum CashAccountStatus { active, suspended, closed }

/// Identity and configuration of an accountable cash/funds location.
///
/// Balances are derived from accepted immutable movements, not stored as a
/// mutable field on this definition.
final class CashAccount {
  CashAccount({
    required this.accountId,
    required this.scope,
    required this.code,
    required this.name,
    required this.currency,
    required this.kind,
    this.status = CashAccountStatus.active,
    required DateTime createdAt,
    this.closedAt,
    required this.revision,
  }) : createdAt = createdAt.toUtc(),
       closedAt = closedAt?.toUtc() {
    _required(accountId, 'accountId');
    _required(code, 'code');
    _required(name, 'name');
    if (revision < 1) {
      throw ArgumentError.value(revision, 'revision', 'Must be positive.');
    }
    if (status == CashAccountStatus.closed && closedAt == null) {
      throw ArgumentError('A closed account requires closedAt.');
    }
    if (status != CashAccountStatus.closed && closedAt != null) {
      throw ArgumentError('Only a closed account may have closedAt.');
    }
    if (closedAt != null && closedAt!.isBefore(this.createdAt)) {
      throw ArgumentError('closedAt cannot precede createdAt.');
    }
  }

  static const int schemaVersion = 1;

  final String accountId;
  final CashScope scope;
  final String code;
  final String name;
  final CurrencyCode currency;
  final CashAccountKind kind;
  final CashAccountStatus status;
  final DateTime createdAt;
  final DateTime? closedAt;

  /// Optimistic-concurrency revision maintained by the durable repository.
  final int revision;

  bool get canAcceptMovements => status == CashAccountStatus.active;
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
