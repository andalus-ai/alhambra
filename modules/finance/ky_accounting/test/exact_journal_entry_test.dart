import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/exact_journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_money/ky_money.dart';

void main() {
  final idr = CurrencyCode('IDR');
  ExactJournalLineDraft line(String id, JournalSide side, String amount) => ExactJournalLineDraft(
    accountId: id, accountName: id, side: side, amount: Money.parse(currency: idr, value: amount),
  );

  group('ExactJournalDraft', () {
    test('balances using exact decimal arithmetic without tolerance', () {
      final draft = ExactJournalDraft(
        id: 'J-1', date: DateTime.utc(2026, 12, 15), reference: 'REF-1',
        description: 'Exact posting', source: JournalSource.manualAdjustment,
        lines: [line('cash', JournalSide.debit, '100000000000000000000.01'), line('equity', JournalSide.credit, '100000000000000000000.01')],
      );
      expect(draft.isBalanced, isTrue);
      expect(draft.debitTotal, Money.parse(currency: idr, value: '100000000000000000000.01'));
    });

    test('does not accept a one-cent imbalance', () {
      final draft = ExactJournalDraft(
        id: 'J-2', date: DateTime.utc(2026, 12, 15), reference: 'REF-2',
        description: 'Unbalanced', source: JournalSource.manualAdjustment,
        lines: [line('cash', JournalSide.debit, '100.00'), line('equity', JournalSide.credit, '99.99')],
      );
      expect(draft.isBalanced, isFalse);
      expect(draft.difference, Money.parse(currency: idr, value: '0.01'));
    });

    test('rejects mixed currencies', () {
      expect(() => ExactJournalDraft(
        id: 'J-3', date: DateTime.utc(2026, 12, 15), reference: 'REF-3',
        description: 'Mixed currencies', source: JournalSource.manualAdjustment,
        lines: [
          line('cash', JournalSide.debit, '10'),
          ExactJournalLineDraft(accountId: 'equity', accountName: 'equity', side: JournalSide.credit,
            amount: Money.parse(currency: CurrencyCode('USD'), value: '10')),
        ],
      ), throwsArgumentError);
    });

    test('round trips a versioned exact-money payload', () {
      final original = ExactJournalDraft(
        id: 'J-4', date: DateTime.utc(2026, 12, 15), reference: 'REF-4',
        description: 'Round trip', source: JournalSource.manualAdjustment,
        lines: [line('cash', JournalSide.debit, '12345678901234567890.125'), line('equity', JournalSide.credit, '12345678901234567890.125')],
      );
      final restored = ExactJournalDraft.fromJson(original.toJson());
      expect(restored.toJson(), original.toJson());
      expect(restored.isBalanced, isTrue);
    });

    test('rejects unsupported schema versions and numeric Money payloads', () {
      final payload = ExactJournalDraft(
        id: 'J-5', date: DateTime.utc(2026, 12, 15), reference: 'REF-5',
        description: 'Strict decode', source: JournalSource.manualAdjustment,
        lines: [line('cash', JournalSide.debit, '10'), line('equity', JournalSide.credit, '10')],
      ).toJson();
      expect(() => ExactJournalDraft.fromJson({...payload, 'schemaVersion': 99}), throwsFormatException);
      final invalid = Map<String, Object?>.from(payload);
      final lines = (invalid['lines'] as List).cast<Map<String, Object?>>();
      lines[0] = {...lines[0], 'amount': {'currency': 'IDR', 'coefficient': 10.0, 'scale': 0}};
      expect(() => ExactJournalDraft.fromJson(invalid), throwsFormatException);
    });
  });
}
