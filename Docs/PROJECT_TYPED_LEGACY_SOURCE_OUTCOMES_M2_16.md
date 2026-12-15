# Project typed legacy snapshot source outcomes M2.16

## Outcome

M2.16 hardens the migration source contract so only a confirmed, successfully decoded legacy snapshot can reach the target store. A source adapter can no longer return `null` for every failure and accidentally make a corrupt, inaccessible or undecryptable snapshot look absent.

The milestone does not implement a concrete LocalDB adapter. The historical backend remains unidentified.

## Historical source evidence

The M2.14 parent commit (`c2acce5fe017d13d0cfe69ebcf8dcff4efed8d2d`) contains the pre-removal implementations of all four snapshot stores. The source proves:

- Four independent preference keys were used: created portfolio, portfolio views, delivery command views and status-update preferences.
- Each adapter called `LocalDBService.initialize` before access, then used `getPreference(key: ...)` and `savePreference(key: ..., value: ...)`.
- Each adapter supplied a different hard-coded encryption-password default. These plaintext literals are present in repository history and must be treated as compromised. They are intentionally not reproduced in this document and must not be restored in source or reused as new encryption credentials.
- The old Project Management package manifest did not declare a dependency that provides `LocalDBService`; the repository files also did not import a defining library. The identifier was therefore not resolvable from the inspected package source.
- The current package manifest still has no such dependency.

This is enough to establish the old adapter call shape, but not the concrete database engine, physical location, encryption algorithm, key derivation, initialization implementation, backup format or deployed application version. No concrete Kaysir/LocalDB source implementation was located in the Alhambra repository history or the accessible Andalus AI repository search. Do not infer an implementation from the class name.

## Host composition evidence

The inspected standalone host initializes Hive under an edition-specific Alhambra application-support directory and opens general boxes for preferences, sessions and chat history. Its inspected composition does not override `projectSnapshotStorageContextProvider` or provide a Project legacy source adapter.

These Hive boxes are not evidence that the old Project values were stored there. Other embedding hosts must be inspected independently.

## M2.16 implementation

`ProjectLegacySnapshotSource.readLegacy` now returns a sealed `ProjectLegacySnapshotReadResult`:

- `ProjectLegacySnapshotMissing`: the adapter successfully checked the source and confirmed the key is absent.
- `ProjectLegacySnapshotAvailable`: the adapter accessed, decrypted (if applicable) and validated the snapshot and completed its required ownership checks.
- `ProjectLegacySnapshotRejected`: the adapter cannot safely proceed; it supplies a typed failure and optional non-sensitive diagnostic code.

Rejected reasons are `corruptData`, `unsupportedSchema`, `decryptionFailed`, `accessDenied`, `ownershipUnverified` and `sourceUnavailable`.

The migrator returns `sourceRejected` with the failure code and does not even read the target for rejected source outcomes. Only a confirmed missing source returns `sourceMissing`. Unexpected adapter exceptions also propagate before target access. Available snapshots expose an unmodifiable top-level map.

## Security requirements

- Treat all historical hard-coded encryption-password defaults as compromised. Do not add them back to package source, examples, tests, logs or docs.
- Do not assume the old passwords are sufficient to recover data: the LocalDB implementation, cryptographic algorithm, salt/IV/metadata handling and deployed versions remain unknown.
- If a legitimate data-recovery requirement is confirmed, the owning host/security operator must approve an isolated, time-bounded recovery process. Retrieve any required legacy key material through an authorized secret-management path; do not place it in Project code, CLI arguments, logs or migration reports.
- Re-encrypt recovered records into the host's current managed key hierarchy. Record key version and migration audit metadata without logging plaintext snapshots or credentials.
- Never interpret decryption failure, parse failure, missing permission or uncertain ownership as a missing key.

## Migration safety

The source adapter must only return `Available` after its required provenance, decoding, schema and ownership checks pass. It must return a typed rejection otherwise. It must not mutate or delete source data.

The existing per-key migrator still does not provide a distributed lock, compare-and-swap, four-key orchestration or operator approval. The host remains responsible for these controls, durable audit, backup and target authorization. Conflicting targets remain untouched; successful writes require read-back verification.

## Validation

Tests were added for every typed rejection, confirmed absence, immutable top-level source map, source exceptions, target non-access on rejected sources, existing-target conflict and read-back verification. They have not been executed in this GitHub-only workflow. No formatter, analyzer, package test or CI success is claimed.

## Remaining gate

M2.17 should not invent a LocalDB implementation. It should either integrate a host-supplied, independently verified legacy source adapter and prove it against real fixture backups, or keep migration blocked and continue tracing the specific deployed host/package version that wrote the data.
