# Finance M1-K — fail-closed posted-ledger hydration

## Scope

This milestone hardens the current version-1 preference snapshot boundary without pretending it is a durable general ledger. It also separates the repository/parser from the external LocalDB SDK so the domain-facing persistence behavior can be tested independently of the unavailable host package.

## Changes

- Move `LocalDbPostedLedgerSnapshotStore` into its own adapter file. The repository contract and snapshot decoder no longer import the external `kaysir` package.
- Require an explicit integer `schemaVersion: 1` and a postings list.
- Reject malformed posting entries and invalid posting payloads as a whole. No malformed record is silently skipped and no partial ledger is installed.
- Wrap storage-read and snapshot-decoding failures in `PostedLedgerSnapshotException`.
- Preserve the repository's existing in-memory state when hydration fails.
- Expose `postedLedgerHydrationStatusProvider` so consumers can distinguish loading, successful empty, and failed hydration states. Consumers displaying authoritative balances/statements must observe this status and must not treat the initial list as a successfully loaded empty ledger.
- Keep posted-ledger clearing blocked by the M1-J append-only guard.

## Compatibility

The version-1 writer shape remains unchanged. Existing version-1 snapshots with valid records continue to load. Unsupported versions and malformed records now fail closed instead of being interpreted as empty or partial data.

No automatic migration, deletion, repair, or overwrite of corrupt data is performed. Preserve the original stored bytes/data for investigation and recovery.

## Tests added

- Valid version-1 snapshot hydrates.
- Unknown schema version is rejected.
- Unknown journal side/source enum values and non-finite/non-positive line amounts are rejected.
- Malformed record is rejected instead of skipped.
- Corrupt snapshot does not partially replace existing in-memory postings.
- Storage read failure is surfaced.
- Append-only clear guard leaves postings unchanged and performs no write.

## Limitations

- No Dart/Flutter test or analyzer result is claimed here.
- The host LocalDB SDK implementation remains unavailable; this does not prove database atomicity, tenant isolation, encryption, backup, restore or multi-process concurrency.
- The default placeholder encryption password remains untouched pending a verified host-managed key and re-key migration.
- The legacy ledger model still uses `double`; this is not an exact-money migration or proof that historical values are financially authoritative.
- The hydration status is an observable signal; watching it also activates the ledger provider and starts hydration. Existing screens must render loading/recovery/error states before treating ledger projections as authoritative.

## Next gate

Obtain the host LocalDB source and platform adapters. Verify transactions, unique constraints, tenant partitioning, key management, migration and backup/restore. Then implement the real `PostingTransactionPort` adapter and run the M1-I conformance suite against the actual database, including multi-process concurrency and crash recovery.
