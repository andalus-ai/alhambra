import '../models/ledger_posting.dart';
import 'package:alhambra_accounting/alhambra_accounting.dart';

export 'package:alhambra_accounting/alhambra_accounting.dart'
    show PostingSourceIdentity, PostingIdempotencyRecord, AccountingPostingAuditRecord, AccountingPostingOutboxMessage;

/// Legacy posting transaction retained for compatibility with double-based
/// callers. New authoritative posting must use ExactAccountingPostingUnitOfWork.
abstract interface class AccountingPostingTransaction {
  Future<LedgerPosting?> findPostingBySource(PostingSourceIdentity source);
  Future<void> insertPosting(LedgerPosting posting);
  Future<void> insertIdempotencyRecord(PostingIdempotencyRecord record);
  Future<void> appendAuditRecord(AccountingPostingAuditRecord record);
  Future<void> appendOutboxMessage(AccountingPostingOutboxMessage message);
}

/// Legacy atomic boundary. It does not certify exact-ledger durability.
abstract interface class AccountingPostingUnitOfWork {
  Future<T> runInTransaction<T>(
    Future<T> Function(AccountingPostingTransaction transaction) action,
  );
}
