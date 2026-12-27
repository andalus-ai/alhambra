import 'package:alhambra_accounting/alhambra_accounting.dart';
import 'package:test/test.dart';

void main() {
  group('Chart of accounts', () {
    test('derives normal balance and default report section', () {
      const account = AccountingAccount(id: 'cash', code: '1000', name: 'Cash',
        type: AccountingAccountType.asset);
      expect(account.normalBalance, NormalBalance.debit);
      expect(account.effectiveReportSection, AccountingReportSection.assets);
    });

    test('validates duplicate codes and parent cycles', () {
      const validator = ChartOfAccountsValidator(requiredPostingCodes: []);
      final result = validator.validate([
        const AccountingAccount(id: 'a', code: '1000', name: 'A',
          type: AccountingAccountType.asset, parentId: 'b'),
        const AccountingAccount(id: 'b', code: '1000', name: 'B',
          type: AccountingAccountType.asset, parentId: 'a'),
      ]);
      expect(result.isValid, isFalse);
      expect(result.issues.any((i) => i.message.contains('already used')), isTrue);
      expect(result.issues.any((i) => i.message.contains('parent cycle')), isTrue);
    });
  });

  group('Financial periods', () {
    final jan = FinancialPeriod(key: '2027-01', label: 'January 2027',
      startsOn: DateTime(2027, 1, 1), endsOn: DateTime(2027, 1, 31));

    test('uses inclusive calendar-day boundaries', () {
      expect(jan.contains(DateTime(2027, 1, 31, 23, 59)), isTrue);
      expect(jan.contains(DateTime(2027, 2, 1)), isFalse);
    });

    test('rejects overlapping periods', () {
      final feb = FinancialPeriod(key: '2027-01b', label: 'Overlap',
        startsOn: DateTime(2027, 1, 20), endsOn: DateTime(2027, 2, 5));
      expect(validateFinancialPeriods([jan, feb]), isNotEmpty);
    });

    test('close and reopen require valid lifecycle and reason', () {
      final closed = jan.close();
      expect(closed.status, FinancialPeriodStatus.closed);
      expect(() => closed.reopen(reason: '  '), throwsArgumentError);
      expect(closed.reopen(reason: 'Approved correction').status,
        FinancialPeriodStatus.reopened);
      expect(() => jan.reopen(reason: 'reason'), throwsStateError);
    });
  });
}
