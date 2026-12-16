# Dashboard preference process restart recovery M21

## Purpose

M21 distinguishes database-handle reopen from application-process recovery.
The native integration runner writes a committed dashboard preference, stops
the application process from outside the app, then launches the same generated
application again and verifies the committed value.

## Two-process protocol

The integration test is compiled in two explicit phases:

1. `M21_PHASE=write`: remove only the dedicated M21 test database, open the
   native sqflite adapter, initialize the existing dashboard preference store,
   and commit a known preference with a stable test revision.
2. The runner externally terminates the generated app process:
   Android uses `adb shell am force-stop`; iOS uses `simctl terminate`.
3. `M21_PHASE=verify`: Flutter launches the same app identity again. A new
   adapter/store instance loads the same database file and verifies revision
   and ordered section IDs.

The runner does not uninstall the app or delete its app data between phases.
The M20 connection-reopen and CAS tests remain in the native lane.

## Evidence boundary

A passing Android emulator or iOS simulator run demonstrates recovery after
an externally requested process termination in that CI environment. It does
not prove sudden power loss, kernel kill at arbitrary write points, physical
device behavior, filesystem corruption recovery, cross-process concurrent
writers, backup/restore, encryption-at-rest or universal durability.

The write phase asserts successful completion of the store's transaction before
the runner terminates the process. This milestone therefore tests committed
data recovery, not SQLite behavior when termination interrupts an in-flight
transaction. A separate fault-injection/native harness is required for that
stronger guarantee.

## Architecture

- Reuses `SqfliteDatabase` and `SqliteDashboardPreferenceStore`.
- Uses a dedicated test database filename and test-only stable revision.
- Keeps app identity, database path and process lifecycle in the generated
  integration host/runner.
- Adds no production runtime dependencies or application lifecycle API.
