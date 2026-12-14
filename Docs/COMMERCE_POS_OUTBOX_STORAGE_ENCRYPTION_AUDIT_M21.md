# Commerce POS outbox storage and encryption safety audit M21

## Decision

M21 is an evidence and safety-boundary milestone. It does not introduce a
production persistence adapter, rotate encryption keys, rewrite existing
snapshots, or claim that POS offline orders are encrypted or crash-durable.

The POS domain package remains storage-independent. The POS host must inject a
durable snapshot store and a host-managed key resolver before enabling the
encrypted legacy adapter path.

## Confirmed repository findings

The audit inspected the current POS outbox repository/provider, POS order
utilities, the M18 persisted-format contract, the pure-Dart POS domain package,
and the shared data/storage packages.

1. The POS repository persists one encoded snapshot through
   `POSOrderSaveOutboxSnapshotStore.read/write`. It preserves a corrupt or
   incompatible snapshot by throwing `POSOrderSaveOutboxCorruptionException`;
   it does not replace it with an empty outbox.
2. The production Riverpod composition fails closed when no host snapshot
   store or encryption-key resolver is configured. The in-memory snapshot
   store is explicitly for tests/transient sessions.
3. A deprecated legacy key resolver still contains an embedded historical
   password. It is a migration compatibility mechanism, not secure key
   management. No production default should select it.
4. `alhambra_data` exposes a `SecureStore` contract, but the inspected
   implementation in that package is in-memory only. The contract alone does
   not prove that a platform secure-storage adapter is installed or available
   to the POS host.
5. The existing `alhambra_data_sqlite` `Sqlite3LocalStore` JSON-encodes values
   into a normal SQLite table. The inspected `Sqlite3Database` opens a regular
   SQLite database and enables WAL for file-backed databases. These sources do
   not establish database encryption, secure key handling, backup encryption,
   or a POS outbox adapter. Do not treat this generic SQLite store as encrypted
   storage.
6. The repository snapshot-store port does not itself define atomic
   read-modify-write, compare-and-swap/revision fencing, cross-process
   serialization, backup/restore, or corruption quarantine. Those guarantees
   must be stated and tested by a concrete host adapter.
7. The persisted compatibility contract remains
   `kaysir.pos.order_outbox.v1` with payload schema
   `kaysir.pos.order.v1`. M18/M19 preserve the field and recovery contract;
   they do not define encryption or storage migration.

## Required host adapter contract

Before a host enables production offline order persistence, its adapter must
document and test:

- **Key ownership:** keys are generated/provisioned by trusted host
  infrastructure and stored using an appropriate platform secure-storage
  implementation. Never hard-code, log, export or commit key material.
- **Key identity/version:** persist a non-secret key identifier and format
  version alongside encrypted data. Resolve old keys for reads during a
  migration window; do not overwrite the only readable copy.
- **Authenticated encryption:** use an established authenticated-encryption
  implementation with unique nonces and integrity verification. Bind the
  tenant/store/device scope and record identity as authenticated associated
  data where supported.
- **Atomic replacement:** write a complete new encrypted snapshot atomically,
  or use a transactional staging/commit protocol. A failed write must leave
  the previous valid snapshot readable.
- **Concurrency:** serialize writers and prevent stale read-modify-write
  operations from overwriting newer outbox state. If multiple processes or
  isolates can write, test that exact deployment model.
- **Recovery:** distinguish missing data, unsupported format, authentication
  failure, malformed plaintext and transient I/O errors. Preserve the original
  bytes for diagnosis/recovery; never silently initialize an empty outbox
  after a decode or authentication failure.
- **Backup/restore:** define whether backups include encrypted snapshots,
  key recovery/escrow and retention. A backup is not recoverable unless the
  required key material remains available under the host's recovery policy.
- **Scope isolation:** partition storage by trusted tenant/store/device scope;
  caller-supplied identifiers are not authorization.
- **Observability:** emit sanitized stable error codes and health metadata only.
  Never log plaintext orders, ciphertext, keys, tokens or raw exception text.

## Non-destructive migration protocol

A future key or storage migration must be a separate reviewed implementation
milestone and follow this sequence:

1. Inventory deployed adapter versions, storage locations, key sources,
   persisted schema versions and backup/restore behavior. Do not infer deployed
   installations from repository code.
2. Read using the existing key and verify authenticated decryption plus the
   existing v1 codec before any mutation.
3. Preserve an immutable recoverable backup of the original encrypted record
   and metadata. Verify backup readability before proceeding.
4. Write the new encrypted representation to a separate versioned/staging
   record using a new key identifier. Do not overwrite the source.
5. Read back and verify authentication, full codec decode, entry count,
   idempotency keys, status/activity data and timestamps.
6. Atomically switch the active pointer/record only after verification. Keep
   the old record and old-key read capability for a documented rollback
   window.
7. On any failure, leave the old record active and report a sanitized,
   actionable recovery state. Never clear queued orders to make migration pass.
8. Retire old key access and source data only after fleet/deployment evidence,
   backup recovery drills and an explicit retention/deprecation decision.

## Required tests before production adapter approval

- write/read across process restart and app termination;
- injected failure before, during and after replacement commit;
- interrupted migration and deterministic resume/rollback;
- wrong key, missing key, tampered ciphertext and unsupported key version;
- malformed/unknown outbox schema while preserving original bytes;
- concurrent writer/stale revision rejection;
- tenant/store scope isolation;
- backup restore with the documented key recovery path;
- device integration tests against the real secure-storage and database
  implementations on every claimed platform.

In-memory fakes may verify repository behavior but cannot prove encryption,
platform secure-storage behavior, SQLite durability, transaction semantics,
cross-process locking or backup recoverability.

## Explicitly deferred

- Selecting a secure-storage plugin or cryptographic package.
- Implementing a POS SQLite/encrypted-database adapter.
- Re-keying existing installations or changing the legacy compatibility key.
- Changing the v1 snapshot/payload schema.
- Claiming exactly-once order submission; delivery remains at-least-once unless
  the full server-side idempotency protocol proves a stronger guarantee.

## Validation

This milestone is a source audit and documentation change. The source findings
were checked against the current `main` files listed above. Dart formatting,
analysis, tests, device integration, deployed-host inspection and recovery
drills were not run by this audit. No production persistence or encryption
guarantee is claimed.
