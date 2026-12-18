import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/journal_approval_seed_data.dart';
import 'finance_snapshot_storage_provider.dart';
import 'local_journal_approval_repository.dart';
import 'journal_approval_repository.dart';

export 'journal_approval_repository.dart';

/// Host-composed repository; storage must be bound to trusted tenant and
/// legal-entity context.
final journalApprovalRepositoryProvider = Provider<JournalApprovalRepository>(
  (ref) {
    final store = ref
        .watch(financeSnapshotStorageProvider)
        .forKey('accounting.journal_approval.snapshot.v1');
    return LocalJournalApprovalRepository(
      store: store,
      requests: seedJournalApprovals(),
    );
  },
);
