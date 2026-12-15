import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'finance_snapshot_storage_provider.dart';
import 'local_financial_report_release_archive_repository.dart';
import 'financial_report_release_archive_repository.dart';

export 'financial_report_release_archive_repository.dart';

/// Host-composed repository; storage must be bound to trusted tenant and
/// legal-entity context.
final financialReportReleaseArchiveRepositoryProvider = Provider<FinancialReportReleaseArchiveRepository>(
  (ref) {
    final store = ref
        .watch(financeSnapshotStorageProvider)
        .forKey('accounting.financial_report_release_archive.snapshot.v1');
    return LocalFinancialReportReleaseArchiveRepository(store: store);
  },
);
