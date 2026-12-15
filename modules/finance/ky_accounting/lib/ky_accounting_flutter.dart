/// Flutter/Riverpod composition entry point for the Accounting capability.
///
/// Keep this separate from the main domain barrel so pure Dart domain consumers
/// do not need to import Flutter application state.
export 'accounting/repositories/finance_snapshot_storage_provider.dart';
export 'accounting/repositories/posted_ledger_repository_provider.dart'
    show postedLedgerSnapshotStoreProvider;
