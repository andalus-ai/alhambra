import 'exact_ledger_posting.dart';
import '../ports/accounting_posting_transaction.dart';

/// Exact-money persistence extension. Legacy posting APIs remain separate.
abstract interface class ExactAccountingPostingTransaction
    implements AccountingPostingTransaction {
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source);
  Future<void> insertExactPosting(ExactLedgerPosting posting);
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record);
}
