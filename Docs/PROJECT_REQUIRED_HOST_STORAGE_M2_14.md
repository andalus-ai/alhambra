# Project required host storage M2.14

## Outcome

The four legacy Project Management snapshot repositories no longer instantiate
an undeclared `LocalDBService` dependency. Their provider composition now
requires one `ProjectPortfolioLegacyStorageContext` supplied by the host.

The provider default throws a clear configuration error. There is no implicit
LocalDB, in-memory or demo fallback. This is deliberate fail-closed behavior:
an absent host adapter must not silently direct data into unscoped storage.

## Preserved behavior

- All four stable snapshot keys remain unchanged.
- Repository serialization and deserialization code is unchanged.
- Created-project, portfolio-view, delivery-command-view and status-update
  preference repositories continue to use the same `ProjectSnapshotStore`
  contract.
- Existing host callback stores remain the persistence boundary.
- No legacy data is read, rewritten, deleted or migrated by this change.

## Host integration

Before mounting legacy Project providers, the host must override
`projectSnapshotStorageContextProvider` with a context built from the same
authenticated session that supplies tenant, workspace and principal scope.
The host adapter must authorize every operation and provide its own durability,
encryption, concurrency and backup guarantees.

Hosts that previously relied on the implicit LocalDB fallback must now provide
an adapter. They must not point the new scoped store at an unscoped key/value
namespace or infer ownership from the current login.

## Migration boundary

This milestone does not claim that old LocalDB values have been migrated.
The original LocalDB implementation is not present as a resolvable dependency
in this package, and its deployed backend/encryption configuration has not
been established. M2.12's read-only source port remains the integration seam:
a host with verified access to the old backend and proof of data ownership can
supply the source adapter and run the non-destructive migration.

Do not remove or overwrite old data as part of host binding. Keep migration
blocked when ownership, decoding, source access or target verification is
uncertain.

## Validation

Provider tests cover one-context binding and the missing-context failure.
Tests, formatter and analyzer have not been executed in this GitHub-only
workflow; no CI success is claimed.
