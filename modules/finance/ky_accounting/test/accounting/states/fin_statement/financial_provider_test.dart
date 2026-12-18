import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/accounting_account.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/models/ledger_posting.dart';
import 'package:ky_accounting/accounting/repositories/posted_ledger_repository.dart';
import 'package:ky_accounting/accounting/states/accounting_core_provider.dart';
import 'package:ky_accounting/accounting/states/fin_statement/financial_provider.dart';
import 'package:ky_accounting/accounting/states/gl/ledger_provider.dart';

void main() {
  test('financial entries exclude the legacy demo ledger stream', () {
    final posting = LedgerPosting(
      id: 'posting-1',
      journalId: 'journal-1',
      entryDate: DateTime(2026, 1, 15),
      postedAt: DateTime(2026, 1, 15, 10),
      reference: 'JE-001',
      description: 'Recognize service revenue',
      source: JournalSource.manualAdjustment,
      lines: const [
        LedgerPostingLine(
          id: 'line-1',
          accountId: 'revenue',
          accountName: 'Service Revenue',
          side: JournalSide.credit,
          amount: 125000,
        ),
      ],
    );
    const revenueAccount = AccountingAccount(
      id: 'revenue',
      code: '4000',
      name: 'Service Revenue',
      type: AccountingAccountType.revenue,
    );

    final container = ProviderContainer(
      overrides: [
        accountingChartProvider.overrideWith((ref) => [revenueAccount]),
        postedLedgerProvider.overrideWith(
          (ref) => PostedLedgerNotifier(
            repository: InMemoryPostedLedgerRepository(postings: [posting]),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    // The legacy demo provider is populated, but it must not contaminate
    // financial statements derived from posted ledger records.
    expect(container.read(ledgerProvider), isNotEmpty);

    final authoritativeLedger = container.read(
      postedLedgerTransactionsProvider,
    );
    expect(authoritativeLedger, hasLength(1));
    expect(authoritativeLedger.single.journalId, 'journal-1');
    expect(authoritativeLedger.single.reference, 'JE-001');

    final entries = container.read(financialEntriesProvider);

    expect(entries, hasLength(1));
    expect(entries.single.name, 'Service Revenue');
    expect(entries.single.amount, 125000);
    expect(entries.single.sourceCategory, 'Posted Adjustment');
  });
}
