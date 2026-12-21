# sqflite initialization and migration failure recovery M26

## Goal

M26 verifies that a failed schema initialization or version upgrade can be
retried safely using the same `SqfliteDatabase` adapter instance. A failed
callback must not leave an incomplete schema or advance SQLite's schema
version.

## Scenarios

- **Initial creation:** `onCreate` creates a table and then throws. The first
  open must fail. A second open, after the test's one-shot failure is consumed,
  must run creation again and expose the complete schema.
- **Version upgrade:** `onUpgrade` adds a column and then throws. The failed
  migration must roll back both the DDL change and the version update. Retrying
  open must execute the migration again and commit the new schema/version.
- **Adapter state:** after each failed open, `isOpen` remains false; the same
  adapter instance is then reused for the successful retry.

The tests inspect `PRAGMA user_version` and actual table columns/data. A
successful future alone is not sufficient evidence of migration integrity.

## Validation lanes

The package tests use file-backed SQLite FFI. The native integration scenario
runs through the actual sqflite plugin in generated Android and iOS hosts.
These are separate evidence lanes; a passing FFI test does not prove native
plugin behavior.

## Evidence limits

The injected failures occur inside host schema callbacks after a successful
schema mutation. They verify transactional rollback and same-instance retry
for callback exceptions. They do not establish recovery from process death
during initialization, power loss, filesystem-full conditions, database
corruption, hardware faults, or every platform/filesystem combination.
