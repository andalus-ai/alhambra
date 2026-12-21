import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/accounting_account.dart';
import 'package:ky_accounting/accounting/accounting_core/models/exact_ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/models/ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/accounting_posting_transaction.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/exact_accounting_posting_transaction.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/exact_posting_context_transaction.dart';
import 'package:ky_accounting/accounting/accounting_core/services/authoritative_exact_posting_context_validator.dart';
import 'package:ky_accounting/accounting/accounting_core/services/exact_posting_coordinator.dart';
import 'package:ky_accounting/accounting/models/financial_period_close.dart';
import 'package:ky_money/ky_money.dart';

void main() {
  final validator = AuthoritativeExactPostingContextValidator();

  ExactPostingCommand command() {
    final currency = CurrencyCode('IDR');
    return ExactPostingCommand(
      source: PostingSourceIdentity(
        tenantId: 'tenant-a',
        companyId: 'company-a',
        sourceSystem: 'billing',
        sourceType: 'invoice',
        sourceId: 'invoice-1',
        eventVersion: 1,
      ),
      posting: ExactLedgerPosting(
        id: 'posting-1',
        journalId: 'journal-1',
        entryDate: DateTime.utc(2026, 12, 31, 23, 59),
        postedAt: DateTime.utc(2026, 12, 31, 23, 59),
        reference: 'INV-1',
        description: 'Invoice posting',
        source: JournalSource.receivableInvoice,
        lines: [
          ExactLedgerPostingLine(
            id: 'line-1',
            accountId: 'cash',
            accountName: 'Cash',
            side: JournalSide.debit,
            amount: Money.parse(currency: currency, value: '100.00'),
          ),
          ExactLedgerPostingLine(
            id: 'line-2',
            accountId: 'revenue',
            accountName: 'Revenue',
            side: JournalSide.credit,
            amount: Money.parse(currency: currency, value: '100.00'),
          ),
        ],
      ),
      actorId: 'actor-1',
      auditId: 'audit-1',
      outboxEventId: 'event-1',
      outboxEventType: 'accounting.posted',
      outboxPayloadJson: '{}',
    );
  }

  AccountingAccount account(String id) => AccountingAccount(
    id: id,
    code: id,
    name: id,
    type: AccountingAccountType.asset,
    currencyCode: 'IDR',
  );

  FinancialPeriodCloseRecord period(FinancialPeriodCloseStatus status) =>
      FinancialPeriodCloseRecord(
        periodKey: '2026-12',
        periodLabel: 'December 2026',
        periodStart: DateTime.utc(2026, 12, 1),
        periodEnd: DateTime.utc(2026, 12, 31),
        status: status,
        closedAt: null,
        closedBy: null,
        reopenedAt: null,
        reopenedBy: null,
        reopenReason: null,
        checklistReadinessRatio: 1,
        blockerCount: 0,
        reportGeneratedAt: DateTime.utc(2026, 12, 31),
      );

  test('accepts active company accounts and an open period at its end boundary', () async {
    final transaction = _ContextTransaction(
      accounts: {'cash': account('cash'), 'revenue': account('revenue')},
      period: period(FinancialPeriodCloseStatus.open),
    );

    expect(await validator.validate(transaction, command()), isNull);
    expect(transaction.accountLookups, 2);
    expect(transaction.periodLookups, 1);
    expect(transaction.lastTenantId, 'tenant-a');
    expect(transaction.lastCompanyId, 'company-a');
  });

  test('rejects a closed period but permits an explicitly reopened period', () async {
    final closed = _ContextTransaction(
      accounts: {'cash': account('cash'), 'revenue': account('revenue')},
      period: period(FinancialPeriodCloseStatus.closed),
    );
    final rejected = await validator.validate(closed, command());
    expect(rejected?.code, ExactPostingFailureCode.validationFailed);
    expect(rejected?.message, contains('closed'));

    final reopened = _ContextTransaction(
      accounts: {'cash': account('cash'), 'revenue': account('revenue')},
      period: period(FinancialPeriodCloseStatus.reopened),
    );
    expect(await validator.validate(reopened, command()), isNull);
  });

  test('rejects missing, inactive, non-postable, and wrong-currency accounts', () async {
    final missing = _ContextTransaction(
      accounts: {'cash': account('cash')},
      period: period(FinancialPeriodCloseStatus.open),
    );
    expect(
      (await validator.validate(missing, command()))?.message,
      contains('does not exist'),
    );

    final inactive = _ContextTransaction(
      accounts: {
        'cash': account('cash').copyWith(isActive: false),
        'revenue': account('revenue'),
      },
      period: period(FinancialPeriodCloseStatus.open),
    );
    expect(
      (await validator.validate(inactive, command()))?.message,
      contains('inactive'),
    );

    final nonPostable = _ContextTransaction(
      accounts: {
        'cash': account('cash'),
        'revenue': account('revenue').copyWith(allowPosting: false),
      },
      period: period(FinancialPeriodCloseStatus.open),
    );
    expect(
      (await validator.validate(nonPostable, command()))?.message,
      contains('does not allow'),
    );

    final wrongCurrency = _ContextTransaction(
      accounts: {
        'cash': account('cash'),
        'revenue': account('revenue').copyWith(currencyCode: 'USD'),
      },
      period: period(FinancialPeriodCloseStatus.open),
    );
    expect(
      (await validator.validate(wrongCurrency, command()))?.message,
      contains('currency'),
    );
  });

  test('fails closed when no authoritative period covers the entry date', () async {
    final transaction = _ContextTransaction(
      accounts: {'cash': account('cash'), 'revenue': account('revenue')},
      period: null,
    );
    expect(
      (await validator.validate(transaction, command()))?.message,
      contains('No authoritative financial period'),
    );
  });

  test('fails closed when the persistence transaction lacks context capability', () async {
    final rejection = await validator.validate(_LedgerOnlyTransaction(), command());
    expect(rejection?.code, ExactPostingFailureCode.validationFailed);
  });
}

final class _ContextTransaction implements ExactPostingContextTransaction {
  _ContextTransaction({required this.accounts, required this.period});

  final Map<String, AccountingAccount> accounts;
  final FinancialPeriodCloseRecord? period;
  int accountLookups = 0;
  int periodLookups = 0;
  String? lastTenantId;
  String? lastCompanyId;

  @override
  Future<AccountingAccount?> findPostingAccount({
    required String tenantId,
    required String companyId,
    required String accountId,
  }) async {
    accountLookups++;
    lastTenantId = tenantId;
    lastCompanyId = companyId;
    return accounts[accountId];
  }

  @override
  Future<FinancialPeriodCloseRecord?> findPostingPeriod({
    required String tenantId,
    required String companyId,
    required DateTime entryDate,
  }) async {
    periodLookups++;
    lastTenantId = tenantId;
    lastCompanyId = companyId;
    return period;
  }

  @override
  Future<LedgerPosting?> findPostingBySource(PostingSourceIdentity source) async => null;
  @override
  Future<void> insertPosting(LedgerPosting posting) async {}
  @override
  Future<void> insertIdempotencyRecord(PostingIdempotencyRecord record) async {}
  @override
  Future<void> appendAuditRecord(AccountingPostingAuditRecord record) async {}
  @override
  Future<void> appendOutboxMessage(AccountingPostingOutboxMessage message) async {}
  @override
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source) async => null;
  @override
  Future<PostingIdempotencyRecord?> findExactIdempotencyRecord(PostingSourceIdentity source) async => null;
  @override
  Future<void> insertExactPosting(PostingSourceIdentity source, ExactLedgerPosting posting) async {}
  @override
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record) async {}
  @override
  Future<void> appendExactAuditRecord(AccountingPostingAuditRecord record) async {}
  @override
  Future<void> appendExactOutboxMessage(AccountingPostingOutboxMessage message) async {}
}

final class _LedgerOnlyTransaction implements ExactAccountingPostingTransaction {
  @override
  Future<LedgerPosting?> findPostingBySource(PostingSourceIdentity source) async => null;
  @override
  Future<void> insertPosting(LedgerPosting posting) async {}
  @override
  Future<void> insertIdempotencyRecord(PostingIdempotencyRecord record) async {}
  @override
  Future<void> appendAuditRecord(AccountingPostingAuditRecord record) async {}
  @override
  Future<void> appendOutboxMessage(AccountingPostingOutboxMessage message) async {}
  @override
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source) async => null;
  @override
  Future<PostingIdempotencyRecord?> findExactIdempotencyRecord(PostingSourceIdentity source) async => null;
  @override
  Future<void> insertExactPosting(PostingSourceIdentity source, ExactLedgerPosting posting) async {}
  @override
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record) async {}
  @override
  Future<void> appendExactAuditRecord(AccountingPostingAuditRecord record) async {}
  @override
  Future<void> appendExactOutboxMessage(AccountingPostingOutboxMessage message) async {}
}
