import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'finance_snapshot_storage_provider.dart';
import 'local_financial_period_close_repository.dart';
import 'financial_period_close_repository.dart';

export 'financial_period_close_repository.dart';

/// Host-composed repository; storage must be bound to trusted tenant and
/// legal-entity context.
final financialPeriodCloseRepositoryProvider = Provider<FinancialPeriodCloseRepository>(
  (ref) {
    final store = ref
        .watch(financeSnapshotStorageProvider)
        .forKey('accounting.financial_period_close.snapshot.v1');
    return LocalFinancialPeriodCloseRepository(
      store: store,
    );
  },
);
