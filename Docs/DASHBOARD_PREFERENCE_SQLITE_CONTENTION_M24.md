# Dashboard preference SQLite contention M24

## Goal

M24 defines and tests the failure boundary when another SQLite connection
holds a write lock while the dashboard preference store attempts a
compare-and-set update.

## Behavior

- The existing `SqliteDashboardPreferenceStore` continues to use the shared
  `alhambra_data.Database` transaction contract and SQLite's transaction
  isolation.
- A lock/busy failure is surfaced to the caller. The preference store does not
  silently retry a transaction whose commit outcome may be uncertain.
- The failed attempt must not overwrite or partially change the last committed
  preference.
- Once contention is resolved, the caller may deliberately reload state and
  retry using the appropriate current revision.

The file-backed FFI test holds a write transaction open on a second independent
connection, gives the attempted writer a bounded busy timeout, verifies the
save fails, releases the lock, confirms the original snapshot remains intact,
and then performs an explicit successful retry.

## Retry policy

Do not add generic automatic retries around `Database.transaction` or
`DashboardPreferenceStore.save`. A generic wrapper cannot reliably infer
whether a backend failure occurred before commit, during commit, or after the
database committed but before the caller received confirmation. Retrying an
ambiguous operation can duplicate side effects or turn a successful write into
a misleading conflict.

A future retry policy must be backend-specific and prove that the failure is
known to be pre-commit, bounded by attempts and elapsed time, and safe for the
specific operation. Revision-based compare-and-set remains required; retries
must not silently refresh the expected revision and overwrite a concurrent
writer.

## Evidence boundary

This milestone adds file-backed SQLite FFI contention coverage. It does not
claim native Android/iOS lock behavior, cross-process writer guarantees,
power-loss durability, or a universal busy-timeout default. The host remains
responsible for connection configuration and caller-facing retry UX.
