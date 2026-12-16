import '../../../models/financial_period_close.dart';
import '../models/accounting_account.dart';
import 'exact_accounting_posting_transaction.dart';

/// Optional capability for authoritative context reads in the ledger
/// transaction. Every lookup MUST scope by tenant and company.
abstract interface class ExactPostingContextTransaction
    implements ExactAccountingPostingTransaction {
  Future<AccountingAccount?> findPostingAccount({
    required String tenantId,
    required String companyId,
    required String accountId,
  });

  /// Returns the unique period covering [entryDate], or null if none exists.
  /// Ambiguous matches must throw rather than selecting an arbitrary period.
  Future<FinancialPeriodCloseRecord?> findPostingPeriod({
    required String tenantId,
    required String companyId,
    required DateTime entryDate,
  });
}
