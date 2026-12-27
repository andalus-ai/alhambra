import 'package:ky_money/ky_money.dart';

import 'cash_account.dart';
import 'cash_count.dart';
import 'cash_movement.dart';
import 'cash_scope.dart';

/// Result of an append attempt. Replays are successful only when the
/// idempotency key and canonical payload fingerprint match the first write.
enum CashAppendDisposition { inserted, replayed }

final class CashAppendReceipt {
  const CashAppendReceipt({
    required this.movementId,
    required this.disposition,
  });

  final String movementId;
  final CashAppendDisposition disposition;
}

/// Durable transaction boundary for authoritative Cash mutations.
///
/// Implementations must commit movement, idempotency identity, immutable audit
/// evidence and the required outbox event atomically. They must serialize
/// competing writes for each affected account and enforce the expected
/// revision supplied by the application service. A transaction must not report
/// success before commit.
abstract interface class CashUnitOfWork {
  Future<T> runInTransaction<T>(
    Future<T> Function(CashTransaction transaction) action,
  );
}

abstract interface class CashTransaction {
  Future<CashAccount?> getAccount(CashScope scope, String accountId);

  /// Creates an account with a unique code within its legal entity. The account
  /// creation and optional opening-balance movement may share this transaction.
  Future<void> createAccount({
    required CashAccount account,
    required String actorId,
    required String reason,
    required DateTime occurredAt,
  });

  /// Applies an audited lifecycle transition using optimistic concurrency.
  /// Active may become suspended or closed; suspended may become active or
  /// closed. Closed is terminal. Closing requires a zero balance and a
  /// non-reusable account identity.
  Future<CashAccount> changeAccountStatus({
    required CashScope scope,
    required String accountId,
    required CashAccountStatus nextStatus,
    required int expectedRevision,
    required String actorId,
    required String reason,
    required DateTime occurredAt,
    DateTime? closedAt,
  });

  /// Returns a balance and the revision from the same consistent snapshot.
  Future<CashAccountBalanceSnapshot?> getBalance(
    CashScope scope,
    String accountId,
  );

  /// Atomically appends a movement and its audit/idempotency/outbox evidence.
  ///
  /// [expectedAccountRevisions] must contain exactly the affected account IDs.
  /// A stale revision or reused idempotency key with a different payload is a
  /// conflict and must abort the enclosing transaction. The adapter must also
  /// verify every account is active, in the movement scope and in the same
  /// currency as the movement. Cross-currency transfers are rejected. An
  /// opening-balance movement is accepted at most once per account and only
  /// when its balance is zero.
  Future<CashAppendReceipt> appendMovement(
    CashMovement movement, {
    required Map<String, int> expectedAccountRevisions,
  });

  /// Records a count against the current account revision. Implementations
  /// must reject a count if the balance/revision changed since it was read.
  /// The application layer must restrict physical counts to supported physical
  /// cash-account kinds and require the expected-balance currency to match.
  /// The count and its immutable audit evidence must commit atomically.
  Future<void> appendCount(CashCount count);
}

/// A point-in-time balance snapshot; the revision changes on every accepted
/// movement that affects the account.
final class CashAccountBalanceSnapshot {
  CashAccountBalanceSnapshot({
    required this.accountId,
    required this.balance,
    required this.accountRevision,
    required DateTime asOf,
  }) : asOf = asOf.toUtc() {
    if (accountId.trim().isEmpty) {
      throw ArgumentError.value(accountId, 'accountId', 'Must not be blank.');
    }
    if (accountRevision < 1) {
      throw ArgumentError.value(
        accountRevision,
        'accountRevision',
        'Must be positive.',
      );
    }
  }

  final String accountId;
  final Money balance;
  final int accountRevision;
  final DateTime asOf;
}
