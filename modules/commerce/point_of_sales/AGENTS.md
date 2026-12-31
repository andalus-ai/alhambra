# POS module contribution rules

These rules apply to `modules/commerce/point_of_sales/**` and refine the
repository-level `AGENTS.md`.

## Capability ownership

- Keep POS domain contracts independent from Flutter widgets, routing, global
  application providers, Kaysir services and concrete persistence engines.
- POS may depend on shared Commerce capability contracts, but must not copy
  Product, Customer, Money, Payment, Inventory or Fulfillment domain models.
- The cashier UI and plugin adapter are composition layers; they must consume
  POS application/domain contracts rather than reimplementing order behavior.
- The Alhambra plugin adapter may depend on `alhambra_plugin_api`; POS domain
  and application packages must not depend on plugin runtime or workbench UI.

## Extraction discipline

- Extract one vertical slice at a time into an explicit package with a
  `pubspec.yaml`, public library entrypoint, dependency declarations and
  package-level tests.
- Do not move source verbatim if it still imports Kaysir application services,
  global providers, router APIs or feature widgets.
- Keep temporary forwarding exports when migrating old imports; maintain one
  implementation and remove forwarding only after consumers migrate.
- Preserve serialized payload schemas, idempotency derivation and offline
  outbox behavior unless a versioned migration is explicitly reviewed.
- Do not replace an unknown persistence implementation with an in-memory
  fallback in production.

- For POS outbox state, activity and codec types, depend on
  `package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart` in
  production code. The legacy `order_save_outbox*.dart` forwarding exports are
  compatibility-only; retain a focused host test that imports them until a
  separately reviewed downstream deprecation/removal milestone.

## Required extraction checks

- Inspect all direct imports and transitive imports before choosing a package
  boundary.
- Verify the package can resolve dependencies without the root Alhambra app.
- Add tests for public API, serialization compatibility, failure handling and
  lifecycle/restart behavior where applicable.
- Update the capability documentation and package compatibility inventory.

## POS outbox persistence and encryption safety

- The POS domain package owns outbox state and codec only; it does not own
  storage, encryption, key management, backup or transport.
- Production composition must inject a durable host-owned snapshot store and
  host-managed key resolver. Keep missing-adapter behavior fail-closed; never
  fall back to an in-memory store for offline sales.
- Never select the deprecated embedded legacy key resolver as a production
  default. Do not log or copy key material into source, fixtures or docs.
- Do not assume `SecureStore` means a platform secure-storage implementation
  is present. Verify the concrete adapter and target platform.
- Do not treat the generic `Sqlite3LocalStore` as encrypted. Its inspected
  implementation stores JSON in a regular SQLite table; encryption and key
  handling require a separately verified adapter.
- A snapshot-store port does not imply atomic read-modify-write, revision
  fencing, cross-process locking, backup/restore or crash durability. State
  and test guarantees at the concrete adapter boundary.
- Preserve the original snapshot on decode, authentication or migration
  failure. Never silently replace corrupt/unknown data with an empty outbox.
- Any key rotation, storage-engine change or persisted-schema migration must
  be a separate, versioned, non-destructive migration with verified backup,
  read-back, rollback and old-key compatibility gates.
- See [POS outbox storage and encryption safety audit M21](../../../Docs/COMMERCE_POS_OUTBOX_STORAGE_ENCRYPTION_AUDIT_M21.md)
  for the confirmed source findings and required acceptance tests.

## POS outbox persistence lifecycle

- Keep snapshot writes serialized in the host notifier; do not allow a later mutation to be overwritten by an earlier asynchronous write.
- Fire-and-forget UI mutations must attach an error observer. Critical lifecycle/checkout paths must explicitly await `flushPersistence()` and handle failures.
- Preserve local mutations that occur while hydration is pending; never apply a stale hydration result over newer in-memory state.
- A later successful full-snapshot write may recover from an earlier failed write, but persistence failure must remain observable until that recovery succeeds.
- Tests using in-memory ports verify orchestration only. They do not establish database atomicity, encryption, crash durability, cross-process locking or backup recoverability.
- See [POS outbox persistence lifecycle M22](../../../Docs/COMMERCE_POS_OUTBOX_PERSISTENCE_LIFECYCLE_M22.md).

## Secure-store key resolver

- Use `SecureStorePOSOrderSaveOutboxEncryptionKeyProvider` to adapt the shared `SecureStore` contract to the POS key-provider port.
- Missing or empty key material must fail closed. Never generate a replacement key or fall back to the deprecated embedded key for an existing database.
- Provisioning/migration of the existing LocalDB key is host-owned and must remain gated on verified database migration and backup behavior.
- The secure-store adapter protects key material only; it does not encrypt SQLite files or snapshots by itself.
- See [POS secure-store key adapter M23](../../../Docs/COMMERCE_POS_SECURE_STORE_KEY_ADAPTER_M23.md).

## POS storage adapter package boundaries (M25)

- Keep the snapshot-store contract in `alhambra_commerce_pos_storage`, an
  engine-neutral package with no Flutter or database dependency. Re-export it
  from the existing host repository while downstream imports migrate.
- Keep optional concrete implementations in separate adapter packages such as
  `alhambra_commerce_pos_sembast`; never import a database engine from the POS
  domain package.
- The Sembast adapter accepts a host-owned database handle. The host owns path,
  open/close lifecycle, platform integration, encryption, backup/restore and
  migration.
- The Sembast spike uses one record replacement in a transaction and validates
  JSON compatibility before opening the transaction. Do not claim that this
  proves cross-process locking, encrypted storage, mobile crash durability or
  backup consistency.
- Do not add the Sembast adapter to the standalone host's default runtime
  dependencies until encryption and Android/iOS device integration gates pass.
- See [POS Sembast snapshot adapter M25](../../../Docs/COMMERCE_POS_SEMBAST_SNAPSHOT_ADAPTER_M25.md).

## POS durable backend selection (M24)

- Before selecting a POS snapshot backend, inspect the existing shared data
  adapters and the standalone host dependency graph. Do not add another
  database engine because a package happens to be available in pubspec.
- `alhambra_data_sembast` is the first candidate for a focused adapter spike,
  not an approved production POS backend. Its existing in-memory tests do not
  prove file-backed Android/iOS persistence, process-kill recovery, encryption
  or backup/restore.
- Do not couple POS domain/application packages directly to Sembast, ObjectBox,
  Hive or SQLite. Keep concrete engines behind a host-owned implementation of
  `POSOrderSaveOutboxSnapshotStore`.
- The generic `LocalStore` CRUD API does not itself promise transactional
  replacement, cross-process serialization, crash durability or encryption.
  State those guarantees only when verified against the selected engine.
- Keep missing adapter/key behavior fail-closed. Never persist an outbox as
  plaintext while describing it as encrypted, and never migrate/re-key legacy
  LocalDB data without a verified backup, read-back and rollback procedure.
- Follow the Android/iOS file-backed integration, restart, corruption,
  concurrency, backup/restore and encryption acceptance gates in
  [POS storage backend readiness M24](../../../Docs/COMMERCE_POS_STORAGE_BACKEND_READINESS_M24.md).


## POS outbox encryption design and activation gate (M26)

- The Sembast POS snapshot adapter stores plaintext JSON and is not approved
  for production sales/customer data.
- The SecureStore key resolver protects key material only; it does not encrypt
  snapshots or database files.
- Do not treat transitive `crypto` / `pointycastle` lockfile entries or the
  legacy `ky_security` module as an approved POS authenticated-encryption
  implementation.
- Keep key resolution, authenticated encryption, envelope encoding, storage
  and host composition as separate responsibilities.
- Any implementation must use a reviewed maintained authenticated-encryption
  library, explicit nonce policy, versioned envelope, trusted-scope AAD,
  fail-closed tamper/wrong-key handling and preservation of the prior record.
- Never silently generate a replacement key for an existing database. Key
  rotation and storage migration require backup, read-back, rollback and
  old-key compatibility evidence.
- Do not activate the Sembast adapter in the standalone host runtime until
  package tests, plaintext-leakage regression, Android/iOS integration,
  backup/restore and restart/recovery gates pass.
- Follow the design and M27 acceptance plan in
  [POS outbox encryption design M26](../../../Docs/COMMERCE_POS_OUTBOX_ENCRYPTION_DESIGN_M26.md).


## POS cryptography dependency gate (M27)

- Do not add `cryptography`, `cryptography_plus`, `pointycastle` or any
  other package to POS runtime dependencies solely because it exposes an
  AES-GCM API. Follow the exact-version security review in
  [POS cryptography dependency evaluation M27](../../../Docs/COMMERCE_POS_CRYPTO_DEPENDENCY_EVALUATION_M27.md).
- M27 did not approve a cryptographic dependency. The Sembast adapter remains
  plaintext and must not be used for production sales/customer data.
- Do not use legacy `ky_security` / `ky_face` encryption helpers for POS.
  Their current implementations do not meet the POS key, nonce, AEAD or
  fail-closed requirements.
- Never substitute AES-CBC/CTR plus a home-grown HMAC composition for an
  approved AEAD provider. Never silently fall back to an unreviewed provider
  or plaintext on any platform.
- A future provider must have exact pinned versions, source review, relevant
  security-report resolution/regression evidence, authenticated AAD and tag
  failure tests, nonce policy, platform-selection tests and mobile integration
  evidence before it can be composed into POS.
- Keep the crypto provider separate from the key resolver, envelope codec,
  Sembast adapter and host lifecycle. SecureStore stores key material; it
  does not encrypt snapshots.

## POS native AES-GCM feasibility gate (M28)

- M28 reviewed the upstream `cryptography_flutter_plus` 3.2.0 AES-GCM source and rejected it for POS production use because the public API can route small payloads and unsupported/plugin-error paths to a background/Dart fallback.
- Do not infer native-only execution from the `FlutterAesGcm` class name or from Android/iOS support claims. The default channel policy has a 2,000-byte minimum; the default fallback is `BackgroundAesGcm`.
- Android excludes 192-bit keys from its native support predicate. Windows/Linux use a background fallback; web does not use the native plugin path. No platform is approved for POS in M28.
- Upstream issues #12/#13/#14 remain open, but their reported tests were against 2.7.1. Do not claim they prove the same defects in 3.0.0 or in the native provider; require exact-version regression and native-provider evidence.
- Never copy upstream crypto/plugin internals, create custom cryptographic primitives, or silently accept fallback for POS. A future provider must prove native selection and fail-closed behavior for small payloads, unsupported algorithms/key sizes, missing plugins and channel failures.
- Keep the Sembast adapter plaintext-only and prohibited for production sales/customer data. No runtime crypto dependency, native bridge, key operation, persisted format or host activation was introduced in M28.
- Follow [POS native AES-GCM feasibility M28](../../../Docs/COMMERCE_POS_NATIVE_AES_GCM_FEASIBILITY_M28.md) for source references, platform disposition and next evidence gates.

## POS native AES-GCM platform architecture gate (M29)

- M29 defines a proposed optional platform package boundary only; it does not implement or approve a production cipher.
- Keep POS domain/storage engine-neutral. Never place MethodChannel, Kotlin, Swift, CryptoKit, Android Keystore or Keychain calls in POS domain/application code.
- The inspected standalone host has an empty Android `MainActivity` and an iOS `AppDelegate` that only registers generated plugins. Prefer a dedicated optional plugin package; do not add POS-specific crypto to generic app entrypoints.
- The existing M23 `POSOrderSaveOutboxEncryptionKeyProvider` returns a Dart String from SecureStore. Do not reinterpret it as a native non-exportable key handle or silently pass it through a new native bridge.
- Any native-only implementation needs a separate opaque key-reference lifecycle: resolve existing key only; provision only after authoritative confirmation of a genuinely new store; no implicit generate, rotate, delete or legacy-key fallback.
- Proposed Android path is JCA AES/GCM/NoPadding with Android Keystore-managed AES keys; proposed iOS path is CryptoKit AES.GCM with Keychain-backed symmetric key material. Do not claim iOS AES keys are Secure Enclave-resident.
- Verify actual Android minSdk before implementation. If Keystore-backed key generation is unavailable on a device, return unsupported and fail closed; no software/Dart fallback.
- Windows, Linux, macOS and Web remain unsupported until separately reviewed.
- Keep Sembast plaintext adapter disabled for production sales/customer data. No key migration, runtime dependency, native source, host activation or persisted format change is authorized by M29.
- Follow [POS native AES-GCM architecture feasibility M29](../../../Docs/COMMERCE_POS_NATIVE_AES_GCM_ARCHITECTURE_M29.md) for the proposed contract, key lifecycle and M30 evidence gates.


## POS native key provisioning and activation gate (M30)

- Never provision a native POS outbox key because a file is absent, a read returns null, a SecureStore item is missing, or an inspection throws. Only an authoritative backend result under an exclusive create/initialization lock can establish a genuinely new store.
- Treat permission, I/O, lock, backup, restore, schema and existence-check uncertainty as `unknown`; fail closed and do not create a key.
- Require a host-only, short-lived, single-use new-store authorization bound to the canonical store identity, authenticated tenant/store scope, random store UUID and exact bootstrap intent. A UI boolean or persisted caller-supplied flag is not authorization.
- Persist a durable pending bootstrap journal before native key creation. Resume only the exact same intent after interruption; a conflicting alias/item, missing manifest or ambiguous journal requires recovery, not replacement-key generation.
- Existing databases, legacy POS outboxes, restored backups and existing manifests must resolve an existing compatible key or enter a separately reviewed migration/recovery flow. Never treat them as new.
- Native key references are opaque identifiers, not key bytes or authorization. Do not pass the M23 Dart password string to the native plugin or reinterpret it as a Keystore/Keychain handle.
- Persist only key ID/version and envelope metadata. Bind encryption AAD to trusted host scope and stable record identity; do not trust scope copied from an envelope.
- If key creation succeeds but manifest commit fails, block POS writes and resume only the exact pending intent. Do not silently delete an orphaned key or create another.
- Android minSdk remains unresolved because the host uses `flutter.minSdkVersion`; resolve it with the supported Flutter SDK before implementation. iOS Runner currently targets 13.0, which still requires build/device verification.
- Define and test database/key backup, restore, reinstall and key-loss behavior before production. Never infer that a restored database has its Keystore key.
- The M30 document is a lifecycle contract only. No native provider, key operation, encrypted adapter or production activation is approved.
- Follow [POS native key provisioning and activation gate M30](../../../Docs/COMMERCE_POS_NATIVE_KEY_PROVISIONING_M30.md).


## POS platform-neutral crypto contract (M31)

- Use `package:alhambra_commerce_pos_crypto/alhambra_commerce_pos_crypto.dart` for the optional POS authenticated-encryption API boundary.
- Keep POS domain and storage packages independent from Flutter, platform channels, Android Keystore, Keychain, CryptoKit and concrete cipher implementations.
- Treat `POSOutboxKeyReference` as non-secret metadata only. Never put raw key bytes, tenant names, store names, customer data or platform aliases in the identifier.
- Implement only the exact AES-256-GCM profile: 256-bit key, fresh provider-generated 96-bit nonce and 128-bit tag. AAD must be canonical and supplied from trusted host scope.
- Providers must return plaintext only after authentication succeeds; return stable sanitized `POSOutboxCryptoException` codes and never expose raw native exceptions or secret-bearing values.
- `POSOutboxKeyReferenceResolver` resolves existing keys only. Do not add key creation/deletion/rotation to ordinary POS APIs until the M30 atomic bootstrap journal and single-use new-store authorization are implemented and tested.
- No software/Dart cipher fallback or plaintext fallback is permitted. Unsupported platform/provider/key conditions fail closed.
- M31 adds contracts and unit tests only. It does not implement or approve Android/iOS native crypto, key provisioning, encrypted storage or production composition.
- Follow [POS platform-neutral crypto contract M31](../../../Docs/COMMERCE_POS_CRYPTO_CONTRACT_M31.md).


## POS bootstrap coordination contract (M32)

- Use `alhambra_commerce_pos_bootstrap` for the optional host bootstrap lifecycle contract; do not reimplement state or scope types in POS feature code.
- Only an atomic host backend inspection under an exclusive lock/serializable transaction may reserve a new store. Missing files, null reads, missing SecureStore entries, permission/I/O failures, existing/empty databases, legacy data and restored backups are never proof of newness.
- A reservation must durably bind trusted tenant/store scope, random store UUID and exact intent before any future native key provisioning.
- Authorization is a host-issued, non-serializable, single-use capability. Its concrete implementation must atomically consume and durably record consumption, rejecting replay, expiry and scope/store/intent mismatch.
- Journal updates require durable compare-and-set revision fencing. A stale writer must not overwrite a newer journal.
- Resume only the exact pending intent. If key creation succeeds but manifest commit fails, block POS writes and enter recovery/resume; never create a replacement key or silently delete an orphaned key.
- The M32 package is a contract, not a verified backend. Do not claim atomicity, durable journal behavior, concurrency safety or crash recovery until a concrete host adapter passes the M32 conformance suite.
- M32 does not add key generation, encryption, native providers or production activation.
- See [POS bootstrap coordination contract M32](../../../Docs/COMMERCE_POS_BOOTSTRAP_CONTRACT_M32.md).


## POS Sembast bootstrap journal adapter (M33)

- Use `SembastPOSOutboxBootstrapJournalStore` only for durable journal read and revision-fenced compare-and-set within the same Sembast Database transaction domain.
- Initial journal creation requires expected revision `-1`, revision `0`, and `reservedNew`; later writes increment revision exactly once.
- Preserve immutable tenant/store scope, store UUID and intent ID. Reject stale revisions, invalid state transitions, key-reference replacement, malformed records and unknown schema/state without resetting the journal.
- This adapter is not a full `POSOutboxBootstrapBackend`: it does not prove a genuinely new store, inspect legacy/external/restore evidence, issue/consume one-use authorization, or provision keys.
- Do not claim cross-process locking, mobile crash durability, encryption or backup/restore consistency from Sembast transaction tests. Keep the adapter optional and do not enable it in production POS composition.
- The Sembast POS snapshot adapter remains plaintext and prohibited for production sales/customer data.
- See [POS Sembast bootstrap journal M33](../../../Docs/COMMERCE_POS_SEMBAST_BOOTSTRAP_JOURNAL_M33.md).


## POS bootstrap evidence policy (M34)

- Use the evidence inventory and deterministic classifier in
  `package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart`;
  do not create a parallel POS-specific evidence vocabulary.
- A store is new only when every required evidence category is authoritatively
  absent and the complete inspection occurred under one verified host-owned
  exclusive lock or serializable transaction.
- Existing-but-empty databases, outbox records, manifests, journals, legacy
  persistence, schema markers, restored/imported backups and prior store/key
  metadata are all part of the evidence inventory.
- Missing categories, null/unavailable reads, permission/I/O failures,
  malformed/unknown schemas and incomplete restore provenance are unknown,
  never absent. Any positive evidence means existing.
- `inspectionWasAtomic` is a host attestation, not proof of atomicity. Do not
  set it to true unless the concrete host implementation has a verified
  concurrency boundary covering every evidence source.
- The M33 Sembast journal transaction does not cover legacy files, external
  manifests, backup provenance or native key stores; it cannot alone authorize
  new-store bootstrap.
- M34 does not implement authorization issuance/consumption or key provisioning.
  Keep replay/expiry/scope/store/intent protection host-owned and fail-closed;
  do not generate keys or activate plaintext Sembast snapshots.
- See [POS bootstrap evidence policy M34](../../../Docs/architecture/commerce/COMMERCE_POS_BOOTSTRAP_EVIDENCE_M34.md).


## POS bootstrap reservation evidence gate (M35)

- A `POSOutboxBootstrapReserved` result must include the complete M34 evidence
  inventory. Its constructor validates that the inventory classifies as
  `newStore`, the journal is `reservedNew`, and the authorization matches
  the journal's exact tenant/store scope, store UUID and intent.
- Do not bypass the reservation type or recreate equivalent local result
  classes in host code.
- The atomicity flag is only a host attestation. It does not create a lock or
  prove serializable isolation. A concrete backend must prove that all database,
  outbox, manifest, journal, legacy, schema, backup/restore and key metadata
  evidence is covered by one enforceable boundary.
- Do not use `POSOrderSaveOutboxRepository.load()` returning an empty domain
  outbox for a null snapshot as evidence that a store is new. Preserve storage
  existence, empty-database, read failure and unavailable states separately.
- Current Sembast snapshot/journal transactions do not cover legacy LocalDB,
  external manifests, backup provenance or native secure-key metadata. Do not
  compose independent reads and a final journal CAS and call it atomic.
- The M13 audit found the LocalDB implementation and `kaysir` dependency
  absent from the checked-in standalone host package graph. Obtain the actual
  dependency source/version and supported lifecycle/locking API before any
  concrete coordinator or migration.
- No concrete POS bootstrap backend, durable one-use authorization issuer or
  consumer, key provisioning, crypto provider or production activation is
  approved by M35.
- See [POS bootstrap reservation evidence gate M35](../../../Docs/architecture/commerce/COMMERCE_POS_BOOTSTRAP_RESERVATION_EVIDENCE_GATE_M35.md).

## POS host persistence integration readiness (M37)

- Keep production activation blocked until the owning host proves database lifecycle, file-backed durability, Android/iOS restart and process-kill recovery, cross-writer coordination, tenant/store isolation, authenticated encryption, backup/restore and atomic bootstrap evidence.
- The optional Sembast adapter's file-backed VM tests are adapter evidence only; they do not establish mobile durability, encryption or backup consistency.
- Do not add Sembast, ObjectBox or Hive to the default POS host path based only on package availability. Require a reviewed host-owned adapter and direct dependency closure.
- The legacy LocalDB source/version and migration API remain prerequisites for any re-key or migration. Missing snapshot/key state must never authorize destructive initialization.
- See [POS host persistence integration readiness M37](../../../Docs/architecture/commerce/COMMERCE_POS_HOST_PERSISTENCE_READINESS_M37.md).

## POS storage presence contract (M36)

- Use `POSOrderSaveOutboxSnapshotPresenceStore` when a host can authoritatively
  distinguish an absent snapshot from an existing (including empty) snapshot.
- Treat `POSOrderSaveOutboxSnapshotUnknown` as inconclusive, never as absent.
  Legacy adapters that implement only the original read/write port remain
  compatible and report unknown through `inspectSnapshotPresence()`.
- Do not use the ordinary repository `load()` null-to-empty hydration behavior
  as bootstrap evidence. It is a domain convenience, not a storage inventory.
- Storage presence alone is not proof of a new store. M34/M35 require complete
  atomic evidence across database, manifest, journal, legacy persistence,
  schema, restore provenance and prior key/store metadata.
- Never report absent on permission denial, I/O failure, unavailable storage,
  malformed metadata or an inconclusive read.
- See [POS storage presence contract M36](../../../Docs/architecture/commerce/COMMERCE_POS_STORAGE_PRESENCE_CONTRACT_M36.md).

## Sembast snapshot presence inspection (M38)

- The optional Sembast snapshot adapter implements the additive M36 presence port: successful missing-record lookup is Absent, every readable map including an empty map is Present, and read/type/conversion errors are Unknown.
- Unknown or unreadable records must never be treated as absent, replaced with an empty outbox, or used to authorize new-store bootstrap.
- Presence inspection covers only the outbox snapshot record. It does not replace M34's complete evidence inventory or M35's atomic reservation boundary.
- The Sembast adapter remains plaintext and optional; do not enable it for production sales/customer data or infer mobile durability, encryption, backup/restore or cross-process guarantees from VM tests.
- See [Sembast presence-aware adapter M38](../../../Docs/architecture/commerce/COMMERCE_POS_SEMBAST_PRESENCE_ADAPTER_M38.md).


## POS bootstrap evidence bridge (M39)

- Use the Sembast adapter's `inspectOutboxRecordsEvidence()` to map its
  snapshot-presence result into the shared M34 `outboxRecords` evidence
  category; do not create a parallel evidence vocabulary.
- This observation covers only the POS outbox snapshot. It is not whole-store
  new-store proof and does not establish atomicity across database, manifest,
  journal, legacy, schema, restore or key metadata.
- Preserve `unknown` on unreadable/inconclusive inspection. A present empty
  snapshot is positive evidence; absence of this one record is not enough to
  classify a store as new.
- Do not set `inspectionWasAtomic` unless one host-owned lock or serializable
  transaction has been independently verified to cover every required source.
- See [POS bootstrap evidence bridge M39](../../../Docs/architecture/commerce/COMMERCE_POS_BOOTSTRAP_EVIDENCE_BRIDGE_M39.md).

## POS host evidence-source contract (M40)

- Implement one `POSOutboxBootstrapEvidenceSource` per existing M34 evidence kind; always scope reads with the trusted tenant/store scope.
- Return `unknown` for unavailable, malformed, unreadable or inconclusive sources. Never infer absence from I/O or permission failures.
- The M40 collector is sequential and always marks its inventory non-atomic. It is useful for conservative inspection and existing-store detection only; it cannot authorize new-store bootstrap.
- Do not set `inspectionWasAtomic` by copying or modifying an M40 collector result. A production backend must independently enforce and verify one atomic inspect-and-reserve boundary.
- See [POS host evidence-source contract M40](../../../Docs/architecture/commerce/COMMERCE_POS_HOST_EVIDENCE_SOURCE_CONTRACT_M40.md).

## Persistence and bootstrap ownership

- Follow [Persistence and Bootstrap Capability Ownership M41](../../../Docs/architecture/PERSISTENCE_BOOTSTRAP_CAPABILITY_OWNERSHIP_M41.md) before adding storage, bootstrap, backup, recovery, encryption or conformance abstractions.
- Reuse `alhambra_data` and its existing adapters for genuinely generic storage primitives. Keep POS outbox, evidence categories, bootstrap policy and POS adapters in their existing `alhambra_commerce_pos_*` owners.
- Do not create a duplicate generic persistence/bootstrap/recovery package or rename POS contracts to imply generality. Extract a neutral contract only after a second real domain consumer demonstrates equivalent semantics.
- The sequential POS evidence collector is non-atomic and must never authorize new-store initialization. Production authorization belongs to a host-owned atomic inspect-and-reserve implementation with independently verified concurrency guarantees.
