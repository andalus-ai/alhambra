# Dashboard preference interrupted-write recovery M22

## Purpose

M22 adds a deterministic fault-injection test to the existing Android/iOS
native sqflite integration lane. It tests transaction atomicity when a
preference write fails after SQLite has successfully executed its first
mutation, rather than only testing an exception before any database change.

## Scenario

1. Open a real native `SqfliteDatabase` and initialize the existing
   `SqliteDashboardPreferenceStore` schema.
2. Wrap the same `Database` with a test-only decorator. Its transaction
   wrapper forwards the first SQL mutation to the native transaction and then
   throws a deterministic `StateError`.
3. Assert the preference write fails and the row is not visible through the
   normal store.
4. Close the native connection, create a new adapter instance for the same
   database file, and assert no partial preference exists.
5. Perform a successful write after recovery to verify the database remains
   usable.

The injected failure is in the test harness. No production fault hooks,
alternate database abstraction or duplicate preference store are introduced.

## Validation

The test is copied into the same temporary Flutter host used by the M18–M21
native integration runner and runs independently on Android and iOS lanes.
It uses the native sqflite plugin, not SQLite FFI or an in-memory fake.

## Evidence boundary

A passing emulator/simulator test demonstrates rollback of a deterministic
exception raised after a successful SQL mutation, plus subsequent reopen and
write behavior in that environment. It does not simulate sudden power loss,
process termination at arbitrary machine instructions, storage-controller
failure, filesystem corruption, physical-device behavior, cross-process
concurrent writers, encryption-at-rest or backup/restore.

M21 remains the separate committed-data process-restart test. M22 tests
transaction rollback after an injected callback failure; neither alone proves
all crash-recovery or production durability guarantees.
