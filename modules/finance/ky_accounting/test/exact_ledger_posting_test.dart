import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/exact_ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_money/ky_money.dart';

void main() {
  final idr = CurrencyCode('IDR');
  ExactLedgerPosting make({String id = 'P-1', String postedAt = '2026-12-15T10:00:00Z'}) =>
      ExactLedgerPosting(
        id: id,
        journalId: 'J-1',
        entryDate: DateTime.utc(2026, 12, 15),
        postedAt: DateTime.parse(postedAt),
        reference: 'REF-1',
        description: 'Exact ledger',
        source: JournalSource.manualAdjustment,
        lines: [
          ExactLedgerPostingLine(id: 'L1', accountId: 'cash', accountName: 'Cash',
            side: JournalSide.debit, amount: Money.parse(currency: idr, value: '999999999999999999999.01')),
          ExactLedgerPostingLine(id: 'L2', accountId: 'equity', accountName: 'Equity',
            side: JournalSide.credit, amount: Money.parse(currency: idr, value: '999999999999999999999.01')),
        ],
      );

  test('posted record balances exactly and round trips', () {
    final original = make();
    expect(original.isBalanced, isTrue);
    expect(ExactLedgerPosting.fromJson(original.toJson()).toJson(), original.toJson());
  });

  test('rejects an imbalanced or mixed-currency posting', () {
    expect(() => ExactLedgerPosting(
      id: 'P-2', journalId: 'J-2', entryDate: DateTime.utc(2026),
      postedAt: DateTime.utc(2026), reference: 'R', description: 'Bad',
      source: JournalSource.manualAdjustment,
      lines: [
        ExactLedgerPostingLine(id: '1', accountId: 'a', accountName: 'A', side: JournalSide.debit,
          amount: Money.parse(currency: idr, value: '10')),
        ExactLedgerPostingLine(id: '2', accountId: 'b', accountName: 'B', side: JournalSide.credit,
          amount: Money.parse(currency: idr, value: '9.99')),
      ],
    ), throwsArgumentError);
  });

  test('fingerprint is independent of generated posting ID and posted timestamp', () {
    expect(make(id: 'P-A').contentFingerprint, make(id: 'P-B', postedAt: '2026-12-16T10:00:00Z').contentFingerprint);
  });

  test('fingerprint changes when business payload changes', () {
    final original = make();
    final changed = ExactLedgerPosting(
      id: original.id, journalId: original.journalId, entryDate: original.entryDate,
      postedAt: original.postedAt, reference: 'REF-CHANGED', description: original.description,
      source: original.source, lines: original.lines,
    );
    expect(original.contentFingerprint, isNot(changed.contentFingerprint));
  });
}
