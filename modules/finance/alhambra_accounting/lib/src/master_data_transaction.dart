import 'chart_of_accounts.dart';
import 'financial_period.dart';
import 'persistence_scope.dart';
import 'exact_posting_transaction.dart';
import 'exact_ledger_posting.dart';
import 'posting_records.dart';

/// A value together with its durable optimistic-concurrency revision.
///
/// Revision 1 is assigned when the record is first created. Every successful
/// replacement increments it by exactly one.
class AccountingMasterDataVersion<T> {
  const AccountingMasterDataVersion({required this.value, required this.revision})
    : assert(revision > 0);

  final T value;
  final int revision;
}

/// Immutable evidence of a financial-period state transition.
///
/// The event is appended in the same transaction as the period replacement.
/// Adapters must enforce uniqueness of both [id] and [idempotencyKey] within
/// the supplied accounting persistence scope.
class FinancialPeriodAuditEvent {
  FinancialPeriodAuditEvent({
    required this.id,
    required this.periodKey,
    required this.action,
    required this.occurredAt,
    required this.actorId,
    required this.idempotencyKey,
    this.reason,
    this.reportPackageHash,
    this.reportPackageHashAlgorithm,
    this.closingEntryPostingId,
    this.closingEntryReference,
    this.closingEntryPostedAt,
  }) {
    _require(id, 'id');
    _require(periodKey, 'periodKey');
    _require(actorId, 'actorId');
    _require(idempotencyKey, 'idempotencyKey');
    if (action == FinancialPeriodAuditAction.reopened &&
        (reason == null || reason!.trim().isEmpty)) {
      throw ArgumentError('A reason is required to reopen a financial period.');
    }
    if (reportPackageHash != null && reportPackageHashAlgorithm == null) {
      throw ArgumentError('A report hash algorithm is required with its hash.');
    }
    if (closingEntryPostedAt != null && closingEntryPostingId == null) {
      throw ArgumentError('A closing-entry timestamp requires a posting ID.');
    }
  }

  final String id;
  final String periodKey;
  final FinancialPeriodAuditAction action;
  final DateTime occurredAt;
  final String actorId;
  final String idempotencyKey;
  final String? reason;
  final String? reportPackageHash;
  final String? reportPackageHashAlgorithm;
  final String? closingEntryPostingId;
  final String? closingEntryReference;
  final DateTime? closingEntryPostedAt;
}

enum FinancialPeriodAuditAction { closed, reopened }

/// Transactional integration event emitted by a master-data change.
///
/// Payload is a JSON-compatible snapshot. Adapters persist it in the same
/// transaction as the aggregate and audit event; delivery is handled later by
/// the host outbox dispatcher.
class AccountingMasterDataOutboxMessage {
  AccountingMasterDataOutboxMessage({
    required this.id,
    required this.aggregateType,
    required this.aggregateId,
    required this.eventType,
    required this.occurredAt,
    required this.idempotencyKey,
    required Map<String, Object?> payload,
  }) : payload = Map.unmodifiable(payload) {
    _require(id, 'id');
    _require(aggregateType, 'aggregateType');
    _require(aggregateId, 'aggregateId');
    _require(eventType, 'eventType');
    _require(idempotencyKey, 'idempotencyKey');
  }

  final String id;
  final String aggregateType;
  final String aggregateId;
  final String eventType;
  final DateTime occurredAt;
  final String idempotencyKey;
  final Map<String, Object?> payload;
}

void _require(String value, String name) {
  if (value.trim().isEmpty) throw ArgumentError.value(value, name, 'must not be empty');
}

/// Transaction-scoped persistence operations for Accounting master data.
///
/// Every operation is implicitly scoped by the parent unit of work. An adapter
/// must not accept tenant/company identity from an account, period or caller
/// payload as a replacement for the trusted [AccountingPersistenceScope].
abstract interface class AccountingMasterDataTransaction
    implements ExactAccountingPostingTransaction {
  /// Authoritative account context for posting; lookup must be in this UoW scope.
  Future<AccountingMasterDataVersion<AccountingAccount>?> findPostingAccount(
    String accountId,
  );

  /// Returns the unique period containing [entryDate], or null when none exists.
  /// Ambiguous covering periods must fail closed.
  Future<AccountingMasterDataVersion<FinancialPeriod>?> findPostingPeriod(
    DateTime entryDate,
  );

  Future<AccountingMasterDataVersion<AccountingAccount>?> findAccountById(
    String accountId,
  );

  /// Looks up a code using the adapter's documented canonicalization rule.
  Future<AccountingMasterDataVersion<AccountingAccount>?> findAccountByCode(
    String accountCode,
  );

  Future<List<AccountingMasterDataVersion<AccountingAccount>>> listAccounts();

  /// Creates an account. Fails on duplicate ID or canonical account code.
  Future<AccountingMasterDataVersion<AccountingAccount>> createAccount(
    AccountingAccount account,
  );

  /// Replaces an existing account only when [expectedRevision] still matches.
  /// Fails with a concurrency conflict otherwise.
  Future<AccountingMasterDataVersion<AccountingAccount>> replaceAccount({
    required AccountingAccount account,
    required int expectedRevision,
  });

  Future<AccountingMasterDataVersion<FinancialPeriod>?> findFinancialPeriod(
    String periodKey,
  );

  Future<List<AccountingMasterDataVersion<FinancialPeriod>>> listFinancialPeriods();

  /// Creates a period only when its key and inclusive date range are unique
  /// within this legal entity. Overlap checks must be concurrency-safe.
  Future<AccountingMasterDataVersion<FinancialPeriod>> createFinancialPeriod(
    FinancialPeriod period,
  );

  /// Replaces a period only at the expected revision. If the range changes,
  /// overlap protection must be enforced in this same transaction.
  Future<AccountingMasterDataVersion<FinancialPeriod>> replaceFinancialPeriod({
    required FinancialPeriod period,
    required int expectedRevision,
  });

  /// Appends immutable audit evidence. No update/delete operation is exposed.
  Future<void> appendFinancialPeriodAudit(FinancialPeriodAuditEvent event);

  Future<List<FinancialPeriodAuditEvent>> listFinancialPeriodAudit({
    String? periodKey,
  });

  /// Appends a durable integration event in the same transaction as the
  /// corresponding master-data and audit writes.
  Future<void> appendOutboxMessage(AccountingMasterDataOutboxMessage message);
}

/// Atomic, trusted-scope unit of work for Accounting master data.
///
/// A successful callback commits all changes together. If the callback or
/// commit fails, all changes must roll back. Implementations must define their
/// isolation/locking strategy so concurrent code creation and period overlap
/// cannot both succeed. This contract does not prescribe a database vendor.
abstract interface class AccountingMasterDataUnitOfWork
    implements ExactAccountingPostingUnitOfWork {
  AccountingPersistenceScope get scope;

  /// Combined master-data and exact-ledger transaction. The callback receives
  /// one transaction/session for all operations; it must not open a nested UoW.
  Future<T> runInTransaction<T>(
    Future<T> Function(AccountingMasterDataTransaction transaction) action,
  );
}
