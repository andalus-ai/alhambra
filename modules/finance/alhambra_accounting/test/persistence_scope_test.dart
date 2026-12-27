import 'package:alhambra_accounting/alhambra_accounting.dart';
import 'package:test/test.dart';

void main() {
  group('AccountingPersistenceScope', () {
    test('trims and preserves distinct tenant, legal entity and company IDs', () {
      final scope = AccountingPersistenceScope(
        tenantId: ' tenant-a ',
        legalEntityId: ' entity-a ',
        companyId: ' company-a ',
      );

      expect(scope.tenantId, 'tenant-a');
      expect(scope.legalEntityId, 'entity-a');
      expect(scope.companyId, 'company-a');
    });

    test('rejects blank identifiers', () {
      expect(
        () => AccountingPersistenceScope(
          tenantId: 'tenant-a',
          legalEntityId: ' ',
          companyId: 'company-a',
        ),
        throwsArgumentError,
      );
    });
  });

  group('FinanceSnapshotScope', () {
    test('trims trusted tenant and legal-entity identifiers', () {
      final scope = FinanceSnapshotScope(
        tenantId: ' tenant-a ',
        legalEntityId: ' entity-a ',
      );

      expect(scope.tenantId, 'tenant-a');
      expect(scope.legalEntityId, 'entity-a');
    });

    test('rejects blank identifiers', () {
      expect(
        () => FinanceSnapshotScope(
          tenantId: 'tenant-a',
          legalEntityId: '',
        ),
        throwsArgumentError,
      );
    });
  });
}
