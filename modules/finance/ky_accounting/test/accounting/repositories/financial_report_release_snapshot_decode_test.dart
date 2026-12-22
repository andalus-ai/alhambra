import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/repositories/local_financial_report_release_distribution_repository.dart';
import 'package:ky_accounting/accounting/repositories/local_financial_report_release_signoff_repository.dart';

void main() {
  group('financial report release snapshot decoding', () {
    test('accepts the current empty schema for both independent stores', () {
      const snapshot = <String, dynamic>{
        'schemaVersion': 1,
        'resolutionsByPeriod': <String, dynamic>{},
        'auditEvents': <dynamic>[],
      };

      expect(
        FinancialReportReleaseSignOffRepositorySnapshot.fromJson(snapshot)
            .resolutionsByPeriod,
        isEmpty,
      );
      expect(
        FinancialReportReleaseDistributionRepositorySnapshot.fromJson(snapshot)
            .resolutionsByPeriod,
        isEmpty,
      );
    });

    test('rejects unsupported schema versions instead of treating them as empty', () {
      const snapshot = <String, dynamic>{
        'schemaVersion': 2,
        'resolutionsByPeriod': <String, dynamic>{},
        'auditEvents': <dynamic>[],
      };

      expect(
        () => FinancialReportReleaseSignOffRepositorySnapshot.fromJson(snapshot),
        throwsFormatException,
      );
      expect(
        () => FinancialReportReleaseDistributionRepositorySnapshot.fromJson(snapshot),
        throwsFormatException,
      );
    });

    test('rejects malformed resolution collections', () {
      const snapshot = <String, dynamic>{
        'schemaVersion': 1,
        'resolutionsByPeriod': <String, dynamic>{'FY2026': 'not-an-array'},
        'auditEvents': <dynamic>[],
      };

      expect(
        () => FinancialReportReleaseSignOffRepositorySnapshot.fromJson(snapshot),
        throwsFormatException,
      );
      expect(
        () => FinancialReportReleaseDistributionRepositorySnapshot.fromJson(snapshot),
        throwsFormatException,
      );
    });

    test('rejects malformed audit collections and entries', () {
      const malformedCollection = <String, dynamic>{
        'schemaVersion': 1,
        'resolutionsByPeriod': <String, dynamic>{},
        'auditEvents': 'not-an-array',
      };
      const malformedEntry = <String, dynamic>{
        'schemaVersion': 1,
        'resolutionsByPeriod': <String, dynamic>{},
        'auditEvents': <dynamic>['not-an-object'],
      };

      expect(
        () => FinancialReportReleaseSignOffRepositorySnapshot.fromJson(malformedCollection),
        throwsFormatException,
      );
      expect(
        () => FinancialReportReleaseDistributionRepositorySnapshot.fromJson(malformedCollection),
        throwsFormatException,
      );
      expect(
        () => FinancialReportReleaseSignOffRepositorySnapshot.fromJson(malformedEntry),
        throwsFormatException,
      );
      expect(
        () => FinancialReportReleaseDistributionRepositorySnapshot.fromJson(malformedEntry),
        throwsFormatException,
      );
    });
  });
}
