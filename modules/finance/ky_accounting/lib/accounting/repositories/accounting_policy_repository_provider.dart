import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'finance_snapshot_storage_provider.dart';
import 'local_accounting_policy_repository.dart';
import 'accounting_policy_repository.dart';

export 'accounting_policy_repository.dart';

/// Host-composed repository; storage must be bound to trusted tenant and
/// legal-entity context.
final accountingPolicyRepositoryProvider = Provider<AccountingPolicyRepository>(
  (ref) {
    final store = ref
        .watch(financeSnapshotStorageProvider)
        .forKey('accounting.policy_profile.snapshot.v1');
    return LocalAccountingPolicyRepository(
      store: store,
    );
  },
);
