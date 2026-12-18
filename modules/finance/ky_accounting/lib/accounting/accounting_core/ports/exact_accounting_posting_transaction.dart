import '../models/exact_ledger_posting.dart';
import 'accounting_posting_transaction.dart';

/// Exact-money persistence extension. Legacy posting APIs remain separate.
abstract interface class ExactAccountingPostingTransaction
    implements AccountingPostingTransaction {
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source);
  Future<PostingIdempotencyRecord?> findExactIdempotencyRecord(PostingSourceIdentity source);
  Future<void> insertExactPosting(PostingSourceIdentity source, ExactLedgerPosting posting);
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record);
  Future<void> appendExactAuditRecord(AccountingPostingAuditRecord record);
  Future<void> appendExactOutboxMessage(AccountingPostingOutboxMessage message);
}

/// Separate transaction entry point so legacy adapters/callers remain source compatible.
abstract interface class ExactAccountingPostingUnitOfWork {
  Future<T> runExactInTransaction<T>(
    Future<T> Function(ExactAccountingPostingTransaction transaction) action,
  );
}
