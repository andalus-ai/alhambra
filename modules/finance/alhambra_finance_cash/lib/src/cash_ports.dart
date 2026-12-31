import 'package:ky_money/ky_money.dart';

import 'cash_account.dart';
import 'cash_count.dart';
import 'cash_count_review.dart';
import 'cash_movement.dart';
import 'cash_scope.dart';

enum CashAppendDisposition { inserted, replayed }

final class CashAppendReceipt {
  const CashAppendReceipt({required this.movementId, required this.disposition});
  final String movementId;
  final CashAppendDisposition disposition;
}

abstract interface class CashUnitOfWork {
  Future<T> runInTransaction<T>(Future<T> Function(CashTransaction transaction) action);
}

abstract interface class CashTransaction {
  Future<CashAccount?> getAccount(CashScope scope, String accountId);
  Future<void> createAccount({required CashAccount account, required String actorId, required String reason, required DateTime occurredAt});
  Future<CashAccount> changeAccountStatus({required CashScope scope, required String accountId, required CashAccountStatus nextStatus, required int expectedRevision, required String actorId, required String reason, required DateTime occurredAt, DateTime? closedAt});
  Future<CashAccountBalanceSnapshot?> getBalance(CashScope scope, String accountId);
  Future<CashAppendReceipt> appendMovement(CashMovement movement, {required Map<String, int> expectedAccountRevisions});
  Future<void> appendCount(CashCount count);

  /// Returns the count and its latest review event from one transaction snapshot.
  Future<CashCountReviewSnapshot?> getCountReview(CashScope scope, String countId);

  /// Appends a terminal review decision if the current review revision matches.
  Future<void> appendCountReviewDecision(CashCountReviewDecision decision);
}

final class CashAccountBalanceSnapshot {
  CashAccountBalanceSnapshot({required this.accountId, required this.balance, required this.accountRevision, required DateTime asOf}) : asOf = asOf.toUtc() {
    if (accountId.trim().isEmpty) throw ArgumentError.value(accountId, 'accountId', 'Must not be blank.');
    if (accountRevision < 1) throw ArgumentError.value(accountRevision, 'accountRevision', 'Must be positive.');
  }
  final String accountId;
  final Money balance;
  final int accountRevision;
  final DateTime asOf;
}
