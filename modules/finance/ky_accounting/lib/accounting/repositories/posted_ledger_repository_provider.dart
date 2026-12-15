import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local_posted_ledger_repository.dart';
import 'posted_ledger_repository.dart';

export 'posted_ledger_repository.dart';

/// The host must provide a reviewed store; generic preferences are not a
/// substitute for an authoritative accounting persistence boundary.
final postedLedgerSnapshotStoreProvider =
    Provider<PostedLedgerSnapshotStore>((ref) {
  throw StateError(
    'PostedLedgerSnapshotStore must be supplied by an approved Finance persistence adapter.',
  );
});

final postedLedgerRepositoryProvider =
    Provider<PostedLedgerRepository>((ref) {
  return LocalPostedLedgerRepository(
        store: ref.watch(postedLedgerSnapshotStoreProvider),
      );
});
