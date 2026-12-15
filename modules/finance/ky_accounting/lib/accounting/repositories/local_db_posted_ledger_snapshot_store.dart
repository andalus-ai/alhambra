import '../accounting_core/ports/finance_snapshot_storage.dart';
import 'local_posted_ledger_repository.dart';

/// Compatibility delegate for hosts migrating from the old Kaysir preference
/// adapter. The actual legacy reader must live in the host integration package
/// that owns Kaysir; this package no longer imports that implementation.
@Deprecated('Inject a host-owned PostedLedgerSnapshotStore instead.')
class LocalDbPostedLedgerSnapshotStore implements PostedLedgerSnapshotStore {
  LocalDbPostedLedgerSnapshotStore({required this.delegate});

  static const defaultStorageKey = 'accounting.posted_ledger.snapshot.v1';
  final PostedLedgerSnapshotStore delegate;

  @override
  FinanceSnapshotScope get scope => delegate.scope;

  @override
  Future<Map<String, dynamic>?> read() => delegate.read();

  @override
  Future<void> write(Map<String, dynamic> snapshot) => delegate.write(snapshot);
}
