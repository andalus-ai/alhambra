import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/accounting_master_data_transaction.dart';

void main() {
  group('AccountingPersistenceScope', () {
    test('trims and retains all three trusted identifiers independently', () {
      final scope = AccountingPersistenceScope(
        tenantId: ' tenant-a ',
        legalEntityId: ' legal-entity-a ',
        companyId: ' accounting-company-17 ',
      );

      expect(scope.tenantId, 'tenant-a');
      expect(scope.legalEntityId, 'legal-entity-a');
      expect(scope.companyId, 'accounting-company-17');
      expect(scope.legalEntityId, isNot(scope.companyId));
    });

    test('rejects an empty tenant identifier', () {
      expect(
        () => AccountingPersistenceScope(
          tenantId: ' ',
          legalEntityId: 'legal-entity-a',
          companyId: 'company-a',
        ),
        throwsArgumentError,
      );
    });

    test('rejects an empty legal-entity identifier', () {
      expect(
        () => AccountingPersistenceScope(
          tenantId: 'tenant-a',
          legalEntityId: '',
          companyId: 'company-a',
        ),
        throwsArgumentError,
      );
    });

    test('rejects an empty accounting company identifier', () {
      expect(
        () => AccountingPersistenceScope(
          tenantId: 'tenant-a',
          legalEntityId: 'legal-entity-a',
          companyId: ' ',
        ),
        throwsArgumentError,
      );
    });
  });
}
