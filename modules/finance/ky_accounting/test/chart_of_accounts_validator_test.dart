import 'package:flutter_test/flutter_test.dart';

import '../lib/accounting/accounting_core/models/accounting_account.dart';
import '../lib/accounting/accounting_core/services/chart_of_accounts_validator.dart';

void main() {
  const validator = ChartOfAccountsValidator(requiredPostingCodes: []);

  AccountingAccount account(
    String id, {
    String? parentId,
    String code = '1000',
    bool allowPosting = true,
    bool isActive = true,
    AccountingAccountType type = AccountingAccountType.asset,
  }) {
    return AccountingAccount(
      id: id,
      code: code,
      name: 'Account $id',
      type: type,
      parentId: parentId,
      allowPosting: allowPosting,
      isActive: isActive,
    );
  }

  test('rejects duplicate account identities', () {
    final result = validator.validate([
      account('cash', code: '1000'),
      account('cash', code: '1001'),
    ]);

    expect(result.isValid, isFalse);
    expect(
      result.issues.any((issue) => issue.message.contains('ID cash is duplicated')),
      isTrue,
    );
  });

  test('rejects missing parents and self-parenting', () {
    final result = validator.validate([
      account('orphan', parentId: 'missing'),
      account('self', parentId: 'self', code: '1001'),
    ]);

    expect(result.errorCount, 2);
    expect(
      result.issues.any((issue) => issue.message == 'Parent account is missing or ambiguous.'),
      isTrue,
    );
    expect(
      result.issues.any((issue) => issue.message == 'Account cannot be its own parent.'),
      isTrue,
    );
  });

  test('rejects multi-account parent cycles', () {
    final result = validator.validate([
      account('a', parentId: 'b', code: '1000'),
      account('b', parentId: 'c', code: '1001'),
      account('c', parentId: 'a', code: '1002'),
    ]);

    expect(result.isValid, isFalse);
    expect(
      result.issues.where((issue) => issue.message.contains('parent cycle')).length,
      3,
    );
  });

  test('requires parent and child account types to match', () {
    final result = validator.validate([
      account('parent', code: '1000'),
      account(
        'child',
        parentId: 'parent',
        code: '1001',
        type: AccountingAccountType.expense,
      ),
    ]);

    expect(
      result.issues.any((issue) => issue.message.contains('type must match')),
      isTrue,
    );
  });

  test('warns when a parent account is also postable', () {
    final result = validator.validate([
      account('parent', code: '1000', allowPosting: true),
      account('child', parentId: 'parent', code: '1001'),
    ]);

    expect(
      result.issues.any((issue) => issue.message.contains('should not allow direct posting')),
      isTrue,
    );
  });

  test('rejects required posting account that is not postable', () {
    const requiredValidator = ChartOfAccountsValidator(
      requiredPostingCodes: ['1000'],
    );
    final result = requiredValidator.validate([
      account('cash', code: '1000', allowPosting: false),
    ]);

    expect(result.isValid, isFalse);
    expect(
      result.issues.any((issue) => issue.message.contains('does not allow posting')),
      isTrue,
    );
  });
}
