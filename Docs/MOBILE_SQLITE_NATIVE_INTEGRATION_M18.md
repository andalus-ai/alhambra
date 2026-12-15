# Native SQLite integration verification M18

## Purpose

M18 adds native-plugin integration coverage for the optional
`alhambra_data_sqflite` adapter. The test runs inside a temporary Flutter host
application generated on the CI runner. It exercises the actual sqflite plugin
registration and platform channel on Android and iOS simulators.

## Test behavior

The shared integration test:

1. Resolves the database directory through the sqflite platform API.
2. Opens a host-named SQLite database and creates an application-owned table.
3. Commits a parameter-bound write through the shared
   `DatabaseTransaction` contract.
4. Verifies a failing transaction rolls back.
5. Closes the adapter, constructs a new adapter instance, reopens the same
   file, and verifies only committed data remains.
6. Closes and removes the test database.

The host app is generated in a temporary runner directory; no generated
Android/iOS application boilerplate is added to the reusable adapter package.

## CI lanes

`.github/workflows/alhambra-data-sqflite-mobile.yml` runs independently on:

- Android API 35 emulator (Ubuntu runner).
- An available iPhone simulator (macOS runner).

Both lanes use Flutter stable 3.50.1 and run the same integration test against
the native sqflite plugin. The existing FFI contract workflow remains the fast
package-level test lane.

## Evidence and limits

A passing simulator lane demonstrates that the package resolves, builds,
registers the native plugin, and passes the tested transaction/close/reopen
scenario on that simulator environment. It is not a physical-device test and
does not prove:

- process-kill/relaunch durability (the test closes and reopens adapters in
  one test process);
- multi-process or isolate-level locking;
- behavior across all Android/iOS versions or vendors;
- backup/restore, encryption-at-rest, filesystem-full recovery or corruption
  recovery;
- production suitability for every host schema or workload.

Record actual runner, simulator OS/runtime, Flutter version and workflow
conclusion before updating platform support claims. Android and iOS evidence
must be tracked independently. Do not describe queued or skipped jobs as
passing, and do not silently fall back to another storage engine.

## Ownership

The host continues to own database path, schema, migrations, tenant partition,
encryption, backup and retention policy. The adapter remains optional and
implements the existing `alhambra_data.Database` contract. The pure-Dart
`alhambra_data_sqlite` package and shared contracts are unchanged.
