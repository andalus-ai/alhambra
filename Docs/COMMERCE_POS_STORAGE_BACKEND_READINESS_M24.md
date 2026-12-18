# Commerce POS durable snapshot backend readiness M24

## Purpose

M24 evaluates the storage implementations already present in Alhambra before
selecting a durable POS outbox snapshot adapter. It deliberately does not add a
new database dependency, change the v1 outbox schema, or enable an unverified
backend in the standalone host.

## Confirmed repository findings

### POS contract

- `POSOrderSaveOutboxSnapshotStore` remains a host-owned port with one
  `read()` and one full-snapshot `write()` operation.
- The notifier serializes writes within its own process and exposes write
  failures. That does not provide cross-process locking or database
  transaction guarantees.
- The POS host provider fails closed when no snapshot adapter is configured.
- The secure-store key adapter added in M23 resolves key material only. It
  does not encrypt a snapshot or database file.

### Existing storage implementations

| Implementation | Confirmed source behavior | M24 disposition |
| --- | --- | --- |
| `alhambra_data_sembast` | Pure-Dart Sembast package; exposes file-backed `databaseFactoryIo`, in-memory test factory and JSON-backed `SembastLocalStore`. | Best first candidate for a small POS adapter spike, not yet selected as production backend. |
| `alhambra_data_sqlite` | Pure-Dart `sqlite3` package; its manifest describes desktop/server VM use. `Sqlite3LocalStore` JSON-encodes values into a regular SQLite table. | Do not use as the mobile POS backend or describe as encrypted. |
| Legacy ObjectBox host service | The standalone host manifest includes ObjectBox and its Flutter native libraries. The legacy singleton opens a database under application documents and owns unrelated chat/session/settings/cache entities. | Existing native/mobile integration is relevant evidence, but the service is not a reusable POS adapter and must not be coupled directly to POS. |
| Hive Flutter dependency | The standalone host declares `hive_flutter`; the inspected repository tree did not reveal a canonical POS Hive adapter or an established POS persistence contract. | Dependency presence alone is not evidence of a supported backend. |

The Sembast package's file factory uses `sembast_io`; its API accepts a
caller-supplied path. The host would need to own path selection, directory
creation, lifecycle and close behavior. The package is not currently declared
as a direct dependency of the standalone `alhambra` host. Existing package
tests use the in-memory database factory; they do not establish Android/iOS
file persistence, process-kill recovery, backup/restore or encryption.

## Decision

Do not add a production POS snapshot adapter in M24. Sembast is the preferred
candidate for the next focused adapter spike because it already implements
Alhambra's shared `LocalStore` contract without introducing a second mobile
native plugin. However, the current `LocalStore` contract is only key/value
CRUD and does not express the POS-specific acceptance guarantees. A production
adapter must not infer atomic replacement, crash durability, backup or
encryption from `put()` or from the fact that a database is file-backed.

Do not couple the POS domain or application code to Sembast, ObjectBox, Hive or
SQLite. Keep any concrete adapter in a host/integration package and inject it
through `POSOrderSaveOutboxSnapshotStore`.

## Required next adapter-spike acceptance criteria

1. **Host lifecycle:** host-owned database path, initialization, one shared
   database handle, close/dispose behavior and deterministic test isolation.
2. **Single-record replacement:** write the complete encoded snapshot as one
   storage operation; document the engine's transaction/commit semantics.
3. **Failure preservation:** failed serialization or storage writes must not
   replace the last readable committed snapshot.
4. **Restart recovery:** close/reopen the database and verify the exact v1
   snapshot, including queued entries, idempotency keys and timestamps.
5. **Concurrency:** exercise overlapping writes and multiple store instances;
   document whether serialization is process-local or engine-wide.
6. **Corruption/version handling:** preserve undecodable or unsupported raw
   data for recovery; never convert it to an empty outbox.
7. **Backup/restore:** verify backup consistency while writes are quiesced and
   prove restore/read-back before any migration or key rotation.
8. **Platform evidence:** run real file-backed integration tests on Android
   and iOS, plus desktop VM where supported. Record OS, Flutter/Dart versions
   and device/emulator details. In-memory tests are not platform evidence.
9. **Encryption decision:** explicitly choose either an approved encrypted
   storage engine or a separately reviewed encryption layer. M23's
   `SecureStore` resolver is not encryption of the Sembast/SQLite/ObjectBox
   data file. Do not persist sales/customer data in plaintext under a claim of
   encryption.
10. **Migration safety:** no existing LocalDB data may be overwritten or
    re-keyed until its implementation, source format, backup and rollback
    contract are identified and verified.

## Ownership and dependency rules

- `alhambra_commerce_pos_domain` owns POS outbox state and the v1 codec.
- The POS application owns orchestration and the snapshot-store port.
- The host owns backend selection, database lifecycle, path, encryption,
  backup/restore and migration.
- Shared data packages own reusable storage contracts and engine adapters.
- Do not add a reverse dependency from shared data packages to Commerce/POS.
- Do not introduce another copy of `LocalStore`, a POS-specific Money type,
  or a new database abstraction that duplicates `alhambra_data`.

## Validation status

- Inspected the POS snapshot-store port, provider and notifier lifecycle.
- Inspected the shared `LocalStore` contract, Sembast package manifest,
  file-backed factory, JSON-backed implementation and existing in-memory
  tests.
- Inspected the SQLite JSON store and package platform declaration.
- Inspected the standalone host's ObjectBox/Hive dependencies and the legacy
  ObjectBox service composition.
- Confirmed Sembast is not currently a direct dependency of the standalone
  host and its existing tests do not prove mobile file-backed durability.
- No adapter, database, persisted data, key or migration was changed.
- This documentation-only audit did not run Dart formatting, analyzer, package
  tests or Android/iOS device tests.
