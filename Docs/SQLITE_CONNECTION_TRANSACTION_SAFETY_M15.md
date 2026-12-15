# SQLite connection transaction safety M15

## Scope

M15 hardens the existing `alhambra_data_sqlite` implementation. It does not add a new database abstraction or claim Android/iOS/Web support. The goal is to make the current single-connection SQLite adapter safe against asynchronous interleaving by callers sharing that connection.

## Changes

`Sqlite3Database` now serializes connection lifecycle and operations through one FIFO operation queue:

- `open`, `close`, standalone `query`/ `execute`, and transactions cannot interleave on one connection.
- Transactions acquire a SQLite write reservation with `BEGIN IMMEDIATE` before invoking the callback.
- The callback receives a transaction-scoped `DatabaseTransaction` handle. Its operations execute within the active transaction without re-entering the connection queue.
- The transaction handle is invalidated after commit or rollback, preventing accidental use after its callback has completed.
- Rollback failures do not replace the original operation error. If rollback itself fails, the connection is disposed and marked closed rather than reused in an uncertain state.
- Reopening an already-open instance is idempotent.
- Named SQL parameters that are missing from the supplied parameter map fail with `ArgumentError` rather than silently binding null.

## Concurrency model and limits

The queue protects one `Sqlite3Database` instance and one underlying SQLite connection. It does not coordinate independent database objects, isolates, processes or devices. SQLite's own locking/WAL behavior applies across connections, but cross-process compare-and-set and crash durability must be verified with separate-connection/file-backed tests on each target platform.

A serialized in-process connection is not a distributed lock and does not prove mobile platform support. The M13 dashboard preference adapter still requires a backend with real transaction isolation and durable commits.

## Validation added

The package tests cover:

- Two queued transactions on one connection.
- An unrelated query waiting until the active transaction commits.
- Rejection of a transaction handle retained after callback completion.
- Missing named SQL parameters failing inside a transaction.
- Existing commit, rollback, query, execute and storage adapter behavior.

The focused GitHub Actions workflow runs Dart formatting, static analysis and the package test suite. Passing CI will verify the Dart VM package tests only; it will not establish Android, iOS, desktop or Web support.

## Platform follow-up

A subsequent mobile adapter milestone must evaluate a supported Android/iOS SQLite driver and run device/emulator restart, migration and competing-writer tests. Web remains a separate browser-native transactional storage investigation. Do not advertise platform support based on this connection-level hardening.
