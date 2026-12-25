# alhambra_data_sqlite

Pure-Dart `sqlite3` implementation of selected `alhambra_data` contracts:
`Database`, `OfflineQueue`, `LocalStore` and `LocalRecordStore`.

## Ownership

This is an optional FFI/database adapter. It depends on the neutral
`alhambra_data` contracts and does not add Flutter or vertical capability
dependencies. The host owns database location, lifecycle, file permissions,
backup, encryption-at-rest, migration rollout and recovery.

The adapter serializes operations on a single SQLite connection and uses
transaction-scoped handles. It does not expose raw SQLite connection or
transaction objects to consumers. Do not infer cross-connection/process
atomicity from an instance-local operation queue.

## Local record tenant scope

Local record organization keys are stored using an explicit tag:
`g:` for context-free records and `t:` plus the hexadecimal UTF-8 encoding
for tenant IDs. This is reversible and collision-free for arbitrary tenant
IDs, including `_`, slashes, colons and percent signs.

Initialization applies the legacy key conversion in a transaction and records
the migration marker so repeated initialization does not transform values
again. Legacy `_` rows are treated as context-free, matching the previous
reader behavior. The old representation cannot reveal whether such a row
originally belonged to a real tenant named `_`; that historical ambiguity
cannot be repaired automatically.

For tenant-facing queries, use `pendingSyncRecordsForOrg(organizationId)`.
The unscoped `pendingSyncRecords` getter is for trusted global coordination
only. Tenant IDs are local partition metadata, not authorization credentials.

## Platform boundary

The package describes a pure-Dart `sqlite3` implementation for Dart VM/server
and supported desktop targets. It is not an Android/iOS/Web plugin adapter.
A Flutter mobile implementation must be a separate optional package that
implements the same `alhambra_data.Database` contract and provides independent
Android/iOS build, device lifecycle, restart durability, migration and
competing-connection evidence.

Never silently fall back to preferences or in-memory storage after SQLite
initialization or write failures. See [package agent rules](AGENTS.md).

## Verification

Test entrypoints:
- `test/alhambra_data_sqlite_test.dart`
- `test/local_record_tenant_scope_test.dart`

Run `dart format --output=none --set-exit-if-changed .`,
`dart analyze` and `dart test` from this directory. Dart VM tests do not
establish Android/iOS/Web support or native plugin behavior.
