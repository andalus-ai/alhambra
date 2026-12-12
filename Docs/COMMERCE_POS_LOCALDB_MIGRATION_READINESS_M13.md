# Commerce POS LocalDB migration readiness M13

## Finding

M13 audited whether the POS outbox's LocalDB encryption can be safely migrated
to a host-managed key. The repository does not currently contain enough
dependency or runtime evidence to implement a safe re-key operation.

The outbox source imports
`package:kaysir/services/local_database/local_storage_service.dart` and calls
`LocalDBService.initialize(encryptionPassword: ...)`. However:

- The active standalone host manifest at `alhambra/pubspec.yaml` does not
  declare `kaysir`.
- The corresponding `alhambra/pubspec.lock` contains no `kaysir` package.
- The checked-in `modules/commerce/ky_cashier/pubspec.yaml` is a placeholder
  package manifest and declares only Flutter and test/lint dependencies.
- The repository tree contains no `local_storage_service.dart` or
  LocalDB implementation to inspect.
- The outbox source is under `modules/commerce/point_of_sales/`, which does not
  currently have its own package manifest in this repository.

Consequently, the current source does not establish the actual LocalDB version,
database format, encryption primitive/KDF, storage scope, initialization
singleton behavior, migration/re-key API, backup format, atomicity or rollback
semantics. No claim about these guarantees is made.

## Decision

Do not implement or invoke a guessed LocalDB re-key API. Do not generate a new
key and pass it to `LocalDBService.initialize` on an existing installation.
A different password may make the existing encrypted database inaccessible;
the database may also be shared by unrelated application features.

M12's host-injected key provider remains the intended composition boundary.
Its legacy compatibility provider remains in place until a real migration is
available. This is an explicit temporary compatibility state, not a secure
production default.

## Required dependency and migration evidence

Before implementation can proceed, the owning application must provide:

1. The canonical POS package/application manifest and exact `kaysir`
   dependency source, version and lockfile entry.
2. The LocalDB implementation and documentation for initialization,
   encryption, key derivation, database sharing and platform support.
3. A supported migration API or an approved, tested database export/import
   procedure.
4. A documented backup and restore contract, including where backup bytes are
   stored and how their integrity is verified.
5. Defined behavior for concurrent readers/writers and process termination
   during migration.
6. Evidence that all existing LocalDB consumers can reopen the database after
   migration, not only the POS outbox.

## Safe migration protocol (required design)

Once the dependency contract is available, implement migration as an explicit
host-owned operation:

1. Detect an existing database and its key state without modifying it.
2. Resolve the old key from the legacy source and a new key from platform
   secure storage. A missing secure-store value must not be interpreted as a
   new installation.
3. Quiesce all LocalDB consumers and stop POS outbox writes/synchronization.
4. Create and verify a recoverable backup before changing encryption.
5. Use only the dependency's supported re-key/export-import operation.
6. Reopen the database with the new key and verify representative data,
   including the persisted POS outbox and unrelated shared LocalDB data.
7. Commit the new active-key marker only after verification succeeds.
8. On failure, follow the verified restore procedure; never clear the outbox
   or delete the only backup.
9. Test process termination at every durable transition and prove restart
   recovery is deterministic.
10. Retire the old key only after successful verification and a defined
    retention window.

This sequence is a design requirement, not implemented behavior in M13.

## Alhambra repository hygiene

The POS outbox currently sits outside a package manifest and is not represented
in the standalone host dependency graph. Before enabling it as an installable
Alhambra module/plugin, give it a canonical package boundary, declare every
direct dependency, and add package-level tests. Keep LocalDB implementation
details behind a host adapter; the reusable POS contract must not depend on
an undeclared global singleton.

## Validation status

- Inspected the POS outbox repository/provider source, the standalone host
  manifest and lockfile, the `ky_cashier` manifest, and the repository tree.
- Confirmed the LocalDB implementation and dependency declaration are absent
  from the checked-in package graph described above.
- No key migration, database mutation or destructive operation was attempted.
- Dart format, analyzer and automated tests were not run because this milestone
  changes only documentation and repository contributor guidance.
- M13 is an integration-readiness audit. Production re-keying remains blocked
  until the dependency owner supplies the evidence listed above.
