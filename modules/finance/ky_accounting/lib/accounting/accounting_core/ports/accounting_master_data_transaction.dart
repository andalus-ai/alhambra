import '../../models/financial_period_close.dart';
import '../../models/financial_period_close_audit.dart';
import '../models/accounting_account.dart';
import 'exact_accounting_posting_transaction.dart';
import 'exact_posting_context_transaction.dart';

/// Trusted identity for one accounting persistence transaction.
///
/// [companyId] is the identifier used by the exact-ledger posting contract.
/// The host must explicitly map it to [legalEntityId]; the two values are not
/// assumed to be interchangeable.
final class AccountingPersistenceScope {
  AccountingPersistenceScope({
    required String tenantId,
    required String legalEntityId,
    required String companyId,
  }) : tenantId = tenantId.trim(),
       legalEntityId = legalEntityId.trim(),
       companyId = companyId.trim() {
    if (this.tenantId.isEmpty ||
        this.legalEntityId.isEmpty ||
        this.companyId.isEmpty) {
      throw ArgumentError(
        'Tenant, legal-entity and company identifiers are required.',
      );
    }
  }

  final String tenantId;
  final String legalEntityId;
  final String companyId;
}

/// Transaction capability for the canonical Accounting master data.
///
/// Implementations must read and mutate CoA, financial periods, exact ledger,
/// idempotency, audit and outbox through the same physical transaction/session.
/// All operations are implicitly scoped by [scope]; implementations must not
/// accept tenant/company scope from mutable request or snapshot payloads.
///
/// This is a port, not a persistence implementation. In-memory fixtures may
/// exercise domain behavior but cannot certify durability or concurrency.
abstract interface class AccountingMasterDataTransaction
    implements ExactPostingContextTransaction {
  /// Trusted host scope bound when this transaction was opened.
  AccountingPersistenceScope get scope;

  /// Reads all accounts in this transaction's tenant/company scope.
  Future<List<AccountingAccount>> loadAccounts();

  /// Inserts or updates an account in this transaction's tenant/company scope.
  /// Account identity and code uniqueness must be enforced by persistence.
  Future<void> upsertAccount(AccountingAccount account);

  /// Reads all financial periods in this transaction's tenant/company scope.
  Future<List<FinancialPeriodCloseRecord>> loadFinancialPeriods();

  /// Inserts or updates a period in this transaction's tenant/company scope.
  /// Overlapping/ambiguous period ranges must be rejected by persistence.
  Future<void> upsertFinancialPeriod(FinancialPeriodCloseRecord period);

  /// Reads the audit history for periods in this transaction's scope.
  Future<List<FinancialPeriodCloseAuditEvent>> loadFinancialPeriodAuditEvents();

  /// Appends immutable period-close audit evidence in this transaction.
  Future<void> appendFinancialPeriodAuditEvent(
    FinancialPeriodCloseAuditEvent event,
  );
}

/// Unit of work for the shared Accounting master-data and exact-ledger session.
///
/// A concrete adapter must make both entry points use the same transaction
/// engine and must reject nested/overlapping callbacks. The callback-scoped
/// transaction handle must become unusable after commit or rollback.
abstract interface class AccountingPersistenceUnitOfWork
    implements ExactAccountingPostingUnitOfWork {
  Future<T> runAccountingInTransaction<T>(
    Future<T> Function(AccountingMasterDataTransaction transaction) action,
  );
}
