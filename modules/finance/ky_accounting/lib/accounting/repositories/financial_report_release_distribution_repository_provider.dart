import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'finance_snapshot_storage_provider.dart';
import 'local_financial_report_release_distribution_repository.dart';
import 'financial_report_release_distribution_repository.dart';

export 'financial_report_release_distribution_repository.dart';

/// Host-composed repository; storage must be bound to trusted tenant and
/// legal-entity context.
final financialReportReleaseDistributionRepositoryProvider = Provider<FinancialReportReleaseDistributionRepository>(
  (ref) {
    final store = ref
        .watch(financeSnapshotStorageProvider)
        .forKey('accounting.financial_report_release_distribution.snapshot.v1');
    return LocalFinancialReportReleaseDistributionRepository(store: store);
  },
);
