# Commerce POS Sembast snapshot adapter spike M25

## Outcome

M25 extracts the `POSOrderSaveOutboxSnapshotStore` contract into the
engine-neutral `alhambra_commerce_pos_storage` package, then adds an optional
`alhambra_commerce_pos_sembast` implementation using a caller-owned Sembast
database. The host repository re-exports the extracted contract for source
compatibility. It is a storage-engine integration spike, not an approved production
offline-sales backend.

The optional Sembast adapter package is not added to the standalone `alhambra`
application's runtime dependencies. Only the engine-neutral storage contract
is wired into the host so existing repository imports remain source-compatible.
Hosts must opt in to the Sembast adapter explicitly after the encryption and
device acceptance gates below are met.

## Adapter behavior

- Stores the complete encoded outbox snapshot in one dedicated Sembast record:
  store `pos_order_save_outbox_snapshots`, key `active`.
- Canonicalizes the input with JSON encode/decode before opening a transaction.
  Unsupported values fail before the persisted record is touched.
- Replaces the record inside one Sembast transaction rather than issuing a
  sequence of independent field writes.
- Reads the stored map without interpreting its schema. The existing POS
  repository/codec remains responsible for version validation and corruption
  classification.
- Does not delete, reset, migrate or silently replace an unknown schema.
- Does not open/close the database, select a filesystem path, provision keys,
  encrypt data, or perform backup/restore. The host owns those concerns.

## Guarantees demonstrated by package tests

The package tests are designed to verify:

1. File-backed VM database write/read.
2. Close/reopen recovery from the same file.
3. Preservation of the last committed snapshot when JSON serialization fails.
4. Concurrent writes through the shared database handle without a partial
   snapshot, followed by a deterministic final write.
5. Retention of unknown schema data so the POS codec can reject it without
   destroying the stored bytes/map.

These tests have been added but were not executed in the authoring environment.
They are test specifications, not reported passing results.

## Important limitations

- **No encryption:** Sembast stores the snapshot as ordinary database data.
  M23's SecureStore key resolver only reads key material and does not encrypt
  this database. Do not use this package for production sales/customer data
  until an independently reviewed encryption solution is supplied and tested.
- **No mobile device evidence:** the file-backed test uses `databaseFactoryIo`
  on a Dart VM. It does not prove Android/iOS plugin integration, device
  filesystem behavior, process-kill recovery, backup/restore or OS-level
  protection. Run Flutter integration tests on Android and iOS before host
  activation.
- **No cross-process guarantee:** transaction serialization applies to the
  Sembast database handle. This spike does not establish safe concurrent
  access by multiple processes or independent database handles.
- **No backup/restore contract:** host-level quiescing, backup consistency,
  restore validation and rollback remain unimplemented.
- **No migration:** existing LocalDB/ObjectBox/Hive data is untouched. Do not
  copy, overwrite or re-key it as part of this adapter spike.

## Host composition example

The host should obtain an application-private path, open and own one Sembast
database handle, and inject the adapter through
`posOrderSaveOutboxSnapshotStoreProvider`. The host must also separately
supply the required key resolver and an encryption implementation; this
package itself does not provide encryption.

Do not add this adapter to the application by default. Fail closed when
persistence or key composition is absent.

## Architecture

- `alhambra_commerce_pos_domain`: outbox entities, state and v1 codec.
- `alhambra_commerce_pos_storage`: engine-neutral snapshot-store port; no
  database-engine or Flutter dependency.
- `alhambra_commerce_pos_sembast`: optional adapter; depends on the storage
  port and Sembast, not on the POS domain or host application.
- Host application: database path/lifecycle, platform-specific integration,
  encryption, backup/restore, migration and provider overrides.

The adapter does not add a reverse dependency from shared data packages into
Commerce/POS and does not duplicate the generic `LocalStore` abstraction.

## Validation status

- Added engine-neutral storage-port package and moved the existing port there;
  the host repository re-exports it to preserve existing import compatibility.
- Added optional adapter package, public entrypoint, adapter and five package
  tests, plus a dedicated Dart analyze/test workflow.
- Added the storage-port dependency to the standalone host so the extracted
  contract resolves; the Sembast adapter itself is not a host runtime dependency.
- Dart formatter, dependency resolution, analyzer, package tests and Android/
  iOS device integration tests were not run.
