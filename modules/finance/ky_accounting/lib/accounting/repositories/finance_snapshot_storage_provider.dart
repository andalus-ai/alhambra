import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../accounting_core/ports/finance_snapshot_storage.dart';

/// Required host injection. No global/unscoped preference implementation is
/// supplied by the Accounting package.
final financeSnapshotStorageProvider =
    Provider<FinanceSnapshotStorage>((ref) {
  throw StateError(
    'FinanceSnapshotStorage must be supplied by the host with trusted tenant and legal-entity scope.',
  );
});
