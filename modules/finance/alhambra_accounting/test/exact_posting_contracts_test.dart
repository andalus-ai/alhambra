import 'package:alhambra_accounting/alhambra_accounting.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  final idr = CurrencyCode('IDR');
  ExactJournalLineDraft line(String id, JournalSide side, String amount) =>
      ExactJournalLineDraft(
        accountId: id,
        accountName: id,
        side: side,
        amount: Money.parse(currency: idr, value: amount),
      );

  test('exact journal balances without floating-point tolerance', () {
    final draft = ExactJournalDraft(
      id: 'J-1',
      date: DateTime.utc(2026, 12, 15),
      reference: 'REF-1',
      description: 'Exact posting',
      source: JournalSource.manualAdjustment,
      lines: [
        line('cash', JournalSide.debit, '100000000000000000000.01'),
        line('equity', JournalSide.credit, '100000000000000000000.01'),
      ],
    );
    expect(draft.isBalanced, isTrue);
    expect(draft.debitTotal, Money.parse(currency: idr, value: '100000000000000000000.01'));
  });

  test('journal JSON retains schema and exact Money payload', () {
    final draft = ExactJournalDraft(
      id: 'J-2',
      date: DateTime.utc(2026, 12, 15),
      reference: 'REF-2',
      description: 'Round trip',
      source: JournalSource.manualAdjustment,
      lines: [line('cash', JournalSide.debit, '123.125'), line('equity', JournalSide.credit, '123.125')],
    );
    expect(ExactJournalDraft.fromJson(draft.toJson()).toJson(), draft.toJson());
  });

  test('ledger fingerprint ignores generated posting ID and timestamp', () {
    ExactLedgerPosting posting(String id, DateTime postedAt) => ExactLedgerPosting(
      id: id,
      journalId: 'J-3',
      entryDate: DateTime.utc(2026, 12, 15),
      postedAt: postedAt,
      reference: 'REF-3',
      description: 'Fingerprint',
      source: JournalSource.manualAdjustment,
      lines: [
        ExactLedgerPostingLine(id: 'L-1', accountId: 'cash', accountName: 'Cash', side: JournalSide.debit, amount: Money.parse(currency: idr, value: '10')),
        ExactLedgerPostingLine(id: 'L-2', accountId: 'equity', accountName: 'Equity', side: JournalSide.credit, amount: Money.parse(currency: idr, value: '10')),
      ],
    );
    expect(
      posting('P-1', DateTime.utc(2026, 12, 15, 1)).contentFingerprint,
      posting('P-2', DateTime.utc(2026, 12, 15, 2)).contentFingerprint,
    );
  });

  test('source identity compares all idempotency dimensions', () {
    final first = PostingSourceIdentity(tenantId: 't', companyId: 'c', sourceSystem: 'pos', sourceType: 'receipt', sourceId: 'r-1', eventVersion: 1);
    final replay = PostingSourceIdentity(tenantId: 't', companyId: 'c', sourceSystem: 'pos', sourceType: 'receipt', sourceId: 'r-1', eventVersion: 1);
    final nextVersion = PostingSourceIdentity(tenantId: 't', companyId: 'c', sourceSystem: 'pos', sourceType: 'receipt', sourceId: 'r-1', eventVersion: 2);
    expect(first, replay);
    expect(first, isNot(nextVersion));
  });
}
