import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouContractVersion', () {
    test('parses and orders semantic versions', () {
      final version = NumouContractVersion.parse('2.4.1');
      expect(version, const NumouContractVersion(2, 4, 1));
      expect(version.toString(), '2.4.1');
      expect(
        const NumouContractVersion(2, 5, 0)
            .compareTo(const NumouContractVersion(2, 4, 9)),
        greaterThan(0),
      );
    });

    test('rejects non-semantic or ambiguous version strings', () {
      for (final value in ['v1.2.3', '1.2', '1.2.3-beta', '01.2.3', '']) {
        expect(
          () => NumouContractVersion.parse(value),
          throwsFormatException,
          reason: value,
        );
      }
    });
  });

  group('NumouContractCatalog', () {
    final catalog = NumouContractCatalog([
      NumouContractDescriptor(
        contractId: 'identity.tenant-selection',
        capability: 'identity',
        version: const NumouContractVersion(1, 3, 0),
        source: 'schemas/identity/tenant-selection.yaml',
      ),
      NumouContractDescriptor(
        contractId: 'commerce.orders',
        capability: 'commerce',
        version: const NumouContractVersion(2, 0, 1),
        source: 'schemas/commerce/orders.yaml',
      ),
    ]);

    test('indexes contracts independently by stable contract ID', () {
      expect(catalog.descriptors, hasLength(2));
      expect(
        catalog.find('identity.tenant-selection')?.capability,
        'identity',
      );
      expect(catalog.find('missing'), isNull);
    });

    test('accepts a compatible newer minor or patch in the same major', () {
      final result = catalog.check(const NumouContractRequirement(
        contractId: 'identity.tenant-selection',
        minimumVersion: NumouContractVersion(1, 2, 0),
      ));

      expect(result.compatible, isTrue);
      expect(result.registered?.version, const NumouContractVersion(1, 3, 0));
    });

    test('rejects missing, older and different-major contracts', () {
      final missing = catalog.check(const NumouContractRequirement(
        contractId: 'finance.ledger',
        minimumVersion: NumouContractVersion(1, 0, 0),
      ));
      final older = catalog.check(const NumouContractRequirement(
        contractId: 'identity.tenant-selection',
        minimumVersion: NumouContractVersion(1, 4, 0),
      ));
      final majorMismatch = catalog.check(const NumouContractRequirement(
        contractId: 'commerce.orders',
        minimumVersion: NumouContractVersion(1, 0, 0),
      ));

      expect(missing.compatible, isFalse);
      expect(older.compatible, isFalse);
      expect(majorMismatch.compatible, isFalse);
    });

    test('checks all capability requirements without collapsing results', () {
      final results = catalog.checkAll([
        const NumouContractRequirement(
          contractId: 'identity.tenant-selection',
          minimumVersion: NumouContractVersion(1, 0, 0),
        ),
        const NumouContractRequirement(
          contractId: 'finance.ledger',
          minimumVersion: NumouContractVersion(1, 0, 0),
        ),
      ]);

      expect(results, hasLength(2));
      expect(results.map((result) => result.compatible), [true, false]);
    });

    test('rejects duplicate contract identifiers', () {
      final descriptor = NumouContractDescriptor(
        contractId: 'identity.session',
        capability: 'identity',
        version: const NumouContractVersion(1, 0, 0),
        source: 'schemas/identity/session.yaml',
      );

      expect(
        () => NumouContractCatalog([descriptor, descriptor]),
        throwsArgumentError,
      );
    });
  });
}
