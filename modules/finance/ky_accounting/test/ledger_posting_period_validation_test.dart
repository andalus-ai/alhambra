import 'package:flutter_test/flutter_test.dart';

import '../lib/accounting/accounting_core/models/accounting_account.dart';
import '../lib/accounting/accounting_core/models/journal_entry.dart';
import '../lib/accounting/accounting_core/services/ledger_posting_service.dart';
import '../lib/accounting/models/financial_period_close.dart';

void main() {
  final service = LedgerPostingService(
    now: () => DateTime.utc(2026, 12, 13),
    nextId: () => 'posting-1',
  );

  final period = FinancialPeriodCloseRecord(
    periodKey: '2026-12',
    periodLabel: 'December 2026',
    periodStart: DateTime(2026, 12, 1),
    periodEnd: DateTime(2026, 12, 31),
    status: FinancialPeriodCloseStatus.open,
    closedAt: null,
    closedBy: null,
    reopenedAt: null,
    reopenedBy: null,
    reopenReason: null,
    checklistReadinessRatio: 0,
    blockerCount: 0,
    reportGeneratedAt: DateTime(2026, 12, 1),
  );

  final accounts = <AccountingAccount>[
    const AccountingAccount(
      id: 'cash',
      code: '1000',
      name: 'Cash',
      type: AccountingAccountType.asset,
    ),
    const AccountingAccount(
      id: 'capital',
      code: '3000',
      name: 'Capital',
      type: AccountingAccountType.equity,
    ),
  ];

  JournalDraft draft({DateTime? date}) => JournalDraft(
    id: 'journal-1',
    date: date ?? DateTime(2026, 12, 10),
    reference: 'JV-001',
    description: 'Opening capital',
    source: JournalSource.manualAdjustment,
    lines: const [
      JournalLineDraft(
        accountId: 'cash',
        accountName: 'Cash',
        side: JournalSide.debit,
        amount: 100,
      ),
      JournalLineDraft(
        accountId: 'capital',
        accountName: 'Capital',
        side: JournalSide.credit,
        amount: 100,
      ),
    ],
  );

  test('accepts a balanced journal in an open period', () {
    final result = service.validate(draft(), accounts, period: period);
    expect(result.isValid, isTrue);
  });

  test('rejects posting to a closed period', () {
    final closed = period.copyWith(status: FinancialPeriodCloseStatus.closed);
    final result = service.validate(draft(), accounts, period: closed);

    expect(result.isValid, isFalse);
    expect(
      result.issues,
      contains('Posting is not allowed in a closed financial period'),
    );
  });

  test('rejects journal date outside the selected period', () {
    final result = service.validate(
      draft(date: DateTime(2027, 1, 1)),
      accounts,
      period: period,
    );

    expect(result.isValid, isFalse);
    expect(
      result.issues,
      contains('Journal date is outside the selected financial period'),
    );
  });

  test('rejects non-postable accounts', () {
    final nonPostable = [
      accounts.first.copyWith(allowPosting: false),
      accounts.last,
    ];
    final result = service.validate(draft(), nonPostable, period: period);

    expect(result.isValid, isFalse);
    expect(
      result.issues.any((issue) => issue.contains('does not allow posting')),
      isTrue,
    );
  });

  test('rejects ambiguous duplicate account identities', () {
    final duplicate = [...accounts, accounts.first.copyWith(name: 'Duplicate')];
    final result = service.validate(draft(), duplicate, period: period);

    expect(result.isValid, isFalse);
    expect(
      result.issues,
      contains('Account ID is ambiguous: cash'),
    );
  });

  test('rejects non-finite line amounts', () {
    final invalid = JournalDraft(
      id: 'journal-1',
      date: DateTime(2026, 12, 10),
      reference: 'JV-001',
      description: 'Invalid amount',
      source: JournalSource.manualAdjustment,
      lines: const [
        JournalLineDraft(
          accountId: 'cash',
          accountName: 'Cash',
          side: JournalSide.debit,
          amount: double.infinity,
        ),
        JournalLineDraft(
          accountId: 'capital',
          accountName: 'Capital',
          side: JournalSide.credit,
          amount: 100,
        ),
      ],
    );

    final result = service.validate(invalid, accounts, period: period);
    expect(result.isValid, isFalse);
    expect(
      result.issues.any((issue) => issue.contains('finite and greater than zero')),
      isTrue,
    );
  });

  test('post forwards period validation before creating a ledger posting', () {
    final closed = period.copyWith(status: FinancialPeriodCloseStatus.closed);

    expect(
      () => service.post(draft(), accounts, period: closed),
      throwsA(isA<LedgerPostingException>()),
    );
  });

  test('reopened period permits posting when the date is in range', () {
    final reopened = period.copyWith(status: FinancialPeriodCloseStatus.reopened);
    final result = service.validate(draft(), accounts, period: reopened);

    expect(result.isValid, isTrue);
  });
}
