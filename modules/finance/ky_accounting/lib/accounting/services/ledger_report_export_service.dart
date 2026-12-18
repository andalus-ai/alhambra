import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/financial_report_export.dart';
import '../models/ledger_trx.dart';
import '../models/trial_balance.dart';

/// Builds portable exports from the exact posted-ledger projections shown by
/// the General Ledger and Trial Balance screens.
///
/// Amounts remain legacy double values. The export labels this limitation and
/// does not claim to provide currency-safe statutory output.
class LedgerReportExportService {
  const LedgerReportExportService();

  static const _dateFormat = 'yyyy-MM-dd';

  FinancialReportExportArtifact buildLedgerCsv({
    required List<LedgerTransaction> transactions,
    required DateTime generatedAt,
  }) {
    final rows = <List<dynamic>>[
      ['Report', 'General Ledger'],
      ['Generated at', generatedAt.toIso8601String()],
      ['Amount semantics', 'Legacy double; currency is not encoded in this export'],
      [],
      [
        'Date',
        'Account',
        'Category',
        'Description',
        'Debit',
        'Credit',
        'Reference',
        'Journal ID',
      ],
      ...transactions.map((transaction) => [
        DateFormat(_dateFormat).format(transaction.date),
        _safeText(transaction.account),
        _safeText(transaction.category),
        _safeText(transaction.description),
        transaction.type == TransactionType.debit
            ? transaction.amount.toStringAsFixed(2)
            : '',
        transaction.type == TransactionType.credit
            ? transaction.amount.toStringAsFixed(2)
            : '',
        _safeText(transaction.reference),
        _safeText(transaction.journalId ?? ''),
      ]),
    ];
    return _csvArtifact('general_ledger', rows);
  }

  FinancialReportExportArtifact buildTrialBalanceCsv({
    required TrialBalanceReport report,
    required String periodLabel,
    required DateTime generatedAt,
  }) {
    final rows = <List<dynamic>>[
      ['Report', 'Trial Balance'],
      ['Period', _safeText(periodLabel)],
      ['Generated at', generatedAt.toIso8601String()],
      ['Amount semantics', 'Legacy double; currency is not encoded in this export'],
      [],
      [
        'Account',
        'Category',
        'Opening balance',
        'Debit movement',
        'Credit movement',
        'Closing debit',
        'Closing credit',
        'Entry count',
      ],
      ...report.rows.map((row) => [
        _safeText(row.account),
        _safeText(row.category),
        row.openingBalance.toStringAsFixed(2),
        row.debitMovement.toStringAsFixed(2),
        row.creditMovement.toStringAsFixed(2),
        row.debitBalance.toStringAsFixed(2),
        row.creditBalance.toStringAsFixed(2),
        row.entryCount,
      ]),
      [],
      ['Total debit balances', report.summary.totalDebits.toStringAsFixed(2)],
      ['Total credit balances', report.summary.totalCredits.toStringAsFixed(2)],
      ['Variance', report.summary.variance.toStringAsFixed(2)],
      ['Balanced', report.summary.isBalanced ? 'Yes' : 'No'],
      ['Diagnostics', report.diagnostics.length],
    ];
    return _csvArtifact('trial_balance', rows);
  }

  Future<FinancialReportExportArtifact> buildLedgerPdf({
    required List<LedgerTransaction> transactions,
    required DateTime generatedAt,
  }) {
    return _buildPdf(
      title: 'General Ledger',
      subtitle: 'Generated ${generatedAt.toIso8601String()}',
      headers: const [
        'Date',
        'Account',
        'Description',
        'Debit',
        'Credit',
        'Reference',
      ],
      rows: transactions.map((transaction) => [
        DateFormat(_dateFormat).format(transaction.date),
        transaction.account,
        transaction.description,
        transaction.type == TransactionType.debit
            ? transaction.amount.toStringAsFixed(2)
            : '',
        transaction.type == TransactionType.credit
            ? transaction.amount.toStringAsFixed(2)
            : '',
        transaction.reference,
      ]).toList(),
      fileName: 'general_ledger.pdf',
    );
  }

  Future<FinancialReportExportArtifact> buildTrialBalancePdf({
    required TrialBalanceReport report,
    required String periodLabel,
    required DateTime generatedAt,
  }) {
    return _buildPdf(
      title: 'Trial Balance',
      subtitle: '$periodLabel · Generated ${generatedAt.toIso8601String()}',
      headers: const [
        'Account',
        'Category',
        'Opening',
        'Debit',
        'Credit',
        'Closing debit',
        'Closing credit',
      ],
      rows: report.rows.map((row) => [
        row.account,
        row.category,
        row.openingBalance.toStringAsFixed(2),
        row.debitMovement.toStringAsFixed(2),
        row.creditMovement.toStringAsFixed(2),
        row.debitBalance.toStringAsFixed(2),
        row.creditBalance.toStringAsFixed(2),
      ]).toList(),
      footer: [
        'Total debit balances: ${report.summary.totalDebits.toStringAsFixed(2)}',
        'Total credit balances: ${report.summary.totalCredits.toStringAsFixed(2)}',
        'Variance: ${report.summary.variance.toStringAsFixed(2)}',
        'Balanced: ${report.summary.isBalanced ? 'Yes' : 'No'}',
        'Diagnostics: ${report.diagnostics.length}',
      ],
      fileName: 'trial_balance.pdf',
    );
  }

  FinancialReportExportArtifact _csvArtifact(
    String baseName,
    List<List<dynamic>> rows,
  ) {
    return FinancialReportExportArtifact(
      fileName: '$baseName.csv',
      mimeType: FinancialReportExportFormat.csv.mimeType,
      format: FinancialReportExportFormat.csv,
      bytes: Uint8List.fromList(
        [0xEF, 0xBB, 0xBF, ...utf8.encode(const ListToCsvConverter().convert(rows))],
      ),
    );
  }

  Future<FinancialReportExportArtifact> _buildPdf({
    required String title,
    required String subtitle,
    required List<String> headers,
    required List<List<String>> rows,
    required String fileName,
    List<String> footer = const [],
  }) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        header: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title, style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
            )),
            pw.SizedBox(height: 4),
            pw.Text(subtitle, style: const pw.TextStyle(fontSize: 8)),
            pw.Text(
              'Amounts use legacy double values; currency is not encoded. '
              'Not a statutory or exact-Money report.',
              style: const pw.TextStyle(fontSize: 7),
            ),
            pw.SizedBox(height: 12),
          ],
        ),
        build: (_) => [
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: pw.TextStyle(
              fontSize: 7,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 6),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blueGrey100,
            ),
            cellAlignment: pw.Alignment.centerLeft,
            border: pw.TableBorder.all(
              color: PdfColors.blueGrey200,
              width: 0.35,
            ),
          ),
          if (footer.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            ...footer.map((line) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Text(line, style: const pw.TextStyle(fontSize: 8)),
            )),
          ],
        ],
      ),
    );
    return FinancialReportExportArtifact(
      fileName: fileName,
      mimeType: FinancialReportExportFormat.pdf.mimeType,
      format: FinancialReportExportFormat.pdf,
      bytes: await document.save(),
    );
  }

  String _safeText(String value) {
    final trimmed = value.trimLeft();
    if (trimmed.startsWith('=') ||
        trimmed.startsWith('+') ||
        trimmed.startsWith('-') ||
        trimmed.startsWith('@') ||
        trimmed.startsWith('\t') ||
        trimmed.startsWith('\r')) {
      return "'$value";
    }
    return value;
  }
}
