import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/models/financial_report_export.dart';
import 'package:ky_accounting/accounting/models/ledger_trx.dart';
import 'package:ky_accounting/accounting/services/ledger_report_export_service.dart';
import 'package:ky_accounting/accounting/services/trial_balance_service.dart';

void main() {
  const exportService = LedgerReportExportService();
  final generatedAt = DateTime.utc(2026, 12, 15);

  final transactions = [
    LedgerTransaction(
      id: 'line-debit',
      date: DateTime(2026, 12, 1),
      account: '1000 Cash',
      description: 'Customer receipt',
      type: TransactionType.debit,
      amount: 125000,
      reference: 'RCPT-001',
      category: 'Asset',
      journalId: 'journal-1',
    ),
    LedgerTransaction(
      id: 'line-credit',
      date: DateTime(2026, 12, 1),
      account: '4000 Revenue',
      description: '=HYPERLINK("bad")',
      type: TransactionType.credit,
      amount: 125000,
      reference: 'JE-001',
      category: 'Revenue',
      journalId: 'journal-1',
    ),
  ];

  test('General Ledger CSV contains posted transaction columns and safe text', () {
    final artifact = exportService.buildLedgerCsv(
      transactions: transactions,
      generatedAt: generatedAt,
    );

    expect(artifact.format, FinancialReportExportFormat.csv);
    expect(artifact.fileName, 'general_ledger.csv');
    expect(artifact.bytes.take(3).toList(), [0xEF, 0xBB, 0xBF]);

    final csv = utf8.decode(artifact.bytes.sublist(3));
    expect(csv, contains('Journal ID'));
    expect(csv, contains('RCPT-001'));
    expect(csv, contains('125000.00'));
    expect(csv, contains("'=HYPERLINK"));
    expect(csv, contains('currency is not encoded'));
  });

  test('Trial Balance CSV exports selected report rows and reconciliation totals', () {
    final report = const TrialBalanceService().buildReport(
      transactions: transactions,
    );
    final artifact = exportService.buildTrialBalanceCsv(
      report: report,
      periodLabel: 'December 2026',
      generatedAt: generatedAt,
    );

    final csv = utf8.decode(artifact.bytes.sublist(3));
    expect(artifact.fileName, 'trial_balance.csv');
    expect(csv, contains('December 2026'));
    expect(csv, contains('1000 Cash'));
    expect(csv, contains('4000 Revenue'));
    expect(csv, contains('Total debit balances'));
    expect(csv, contains('Total credit balances'));
    expect(csv, contains('Balanced'));
  });

  test('PDF exports produce PDF artifacts for both ledger reports', () async {
    final ledger = await exportService.buildLedgerPdf(
      transactions: transactions,
      generatedAt: generatedAt,
    );
    final trialBalance = await exportService.buildTrialBalancePdf(
      report: const TrialBalanceService().buildReport(
        transactions: transactions,
      ),
      periodLabel: 'December 2026',
      generatedAt: generatedAt,
    );

    expect(ledger.format, FinancialReportExportFormat.pdf);
    expect(trialBalance.format, FinancialReportExportFormat.pdf);
    expect(ledger.bytes.take(4).toList(), [0x25, 0x50, 0x44, 0x46]);
    expect(trialBalance.bytes.take(4).toList(), [0x25, 0x50, 0x44, 0x46]);
  });
}
