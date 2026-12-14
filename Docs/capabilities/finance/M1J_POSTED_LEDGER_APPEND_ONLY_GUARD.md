# Finance M1-J — append-only posted-ledger guard

## Change

The current `LocalPostedLedgerRepository.clear()` inherited a destructive implementation from its in-memory base class. Calling it cleared the current in-memory postings and queued persistence of an empty snapshot under the default posted-ledger key.

This milestone overrides `clear()` in the local snapshot adapter to throw `UnsupportedError` before any state mutation or persistence scheduling. The legacy method signature remains in place for source compatibility. The in-memory repository retains its reset behavior for non-authoritative/demo use.

## Accounting invariant

Posted ledger history is append-only. Corrections must be represented by reversal or adjustment postings with traceable lineage. A reset is not a correction and must not replace authoritative history with an empty snapshot.

## Scope and limitations

- This is a narrow defensive guard; it does not migrate the application to a durable general ledger.
- The existing preference-shaped snapshot store remains unverified for atomicity, encryption, tenant isolation, backup and restore.
- The hard-coded placeholder encryption password is not changed because existing data/key compatibility has not been established.
- The external `LocalDBService` implementation is still unavailable in the accessible repositories.
- The package imports `package:kaysir/services/local_database/local_storage_service.dart`, which is not declared in this nested package manifest. A package-level Flutter test/analyzer run cannot be honestly claimed until the host dependency/workspace is supplied and resolved.

## Compatibility

The method remains on the shared repository interface so existing callers continue to compile. Calls routed to `LocalPostedLedgerRepository` now fail loudly instead of silently deleting persisted history. Any caller that needs a demo reset must use a separate in-memory/demo repository, not the production local adapter.

## Validation status

Source-level review confirms the override throws before `super.clear()`, state mutation, or `_queuePersist()`. No Dart/Flutter test or analyzer run is claimed in this environment. A host-integrated regression test should assert that calling `clear()` throws, the loaded posting list is unchanged, and the snapshot store receives no write.

## Next gate

Obtain the host LocalDB package/source and its platform adapters. Then verify the real persistence engine, encryption/key lifecycle, tenant partitioning, transaction semantics, schema migration, backup and restore. Only after those guarantees are established should Finance replace the legacy snapshots with the awaited, scoped posting transaction adapter.
