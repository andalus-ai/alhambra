import 'exact_ledger_posting.dart';
import 'posting_records.dart';

/// Exact-money transaction. Implementations must atomically commit or roll
/// back ledger, source idempotency, immutable audit and outbox writes.
abstract interface class ExactAccountingPostingTransaction {
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source);
  Future<PostingIdempotencyRecord?> findExactIdempotencyRecord(PostingSourceIdentity source);
  Future<void> insertExactPosting(PostingSourceIdentity source, ExactLedgerPosting posting);
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record);
  Future<void> appendExactAuditRecord(AccountingPostingAuditRecord record);
  Future<void> appendExactOutboxMessage(AccountingPostingOutboxMessage message);
}

/// Unit of work for exact-money posting.
abstract interface class ExactAccountingPostingUnitOfWork {
  Future<T> runExactInTransaction<T>(Future<T> Function(ExactAccountingPostingTransaction transaction) action);
}
