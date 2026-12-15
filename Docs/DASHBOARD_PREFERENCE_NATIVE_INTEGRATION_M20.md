# Native dashboard preference integration M20

## Purpose

M20 extends the existing generated Flutter integration host to exercise the
real dashboard preference store on Android and iOS through the native sqflite
plugin. It builds on M19's FFI-backed conformance tests; it does not replace
them.

## Native coverage

The integration test composes the existing `SqfliteDatabase` and
`SqliteDashboardPreferenceStore` and verifies:

- create-only preference persistence and conflict preservation;
- a current-revision update followed by stale-revision rejection;
- reload of the committed layout after closing and reopening the native DB;
- independent user, workspace and tenant partitions.

The generated host receives local path dependencies on
`alhambra_data_sqflite` and `alhambra_plugin_host`. The latter remains an
integration-host dependency only; it is not added to the host package's runtime
manifest. The native runner executes both the low-level adapter test and this
higher-level preference-store test on each selected target.

## CI and evidence boundary

The Android emulator and iOS simulator jobs run the same integration suite.
Pull-request path filters include the integration test sources and runner so
changes cannot silently bypass the native lane.

A passing simulator/emulator run establishes that the tested plugin path and
preference-store behavior work in those CI environments. It does not establish
physical-device behavior, process-kill recovery, multi-process locking,
encryption-at-rest, backup/restore, filesystem-full handling, corruption
recovery or universal durability. Record actual job results before making
platform-support claims.

## Architecture

- Reuses the shared `alhambra_data.Database` contract.
- Reuses the single `SqliteDashboardPreferenceStore` implementation.
- Keeps trusted scope derivation and database lifecycle with the application
  host.
- Does not add native SQLite as a mandatory dependency of plugin host or UI.
