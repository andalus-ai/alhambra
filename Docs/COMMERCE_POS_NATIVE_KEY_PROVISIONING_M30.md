# Commerce POS native key provisioning and activation gate M30

## Decision

M30 defines the safe bootstrap protocol for a future Android/iOS native POS outbox key provider. It is a lifecycle and activation-contract milestone, not a cryptographic implementation or production approval.

The current POS snapshot adapters remain unsuitable for production sales/customer data: the optional Sembast adapter stores plaintext JSON, and the M23 SecureStore adapter resolves a Dart `String` rather than a native opaque key reference. Do not enable either as an encrypted POS store.

M30 authorizes no key generation, key migration, data rewrite, encryption dependency, native plugin, or host activation.

## Source findings verified against main

- Android `alhambra/android/app/build.gradle.kts` still assigns `minSdk = flutter.minSdkVersion`; the repository does not pin the resolved numeric minimum. `settings.gradle.kts` requires a local Flutter SDK path, so the effective value cannot be established from the committed Gradle source alone.
- iOS Runner build settings declare `IPHONEOS_DEPLOYMENT_TARGET = 13.0`. This is a project setting, not proof of a successful CryptoKit build or device behavior.
- The POS repository treats a missing snapshot as an empty outbox. That behavior is valid for ordinary repository loading but is insufficient evidence that a database is new and safe for first-time key provisioning.
- The M23 key resolver returns a password string from SecureStore. It must remain separate from a future native Keystore/Keychain key-reference API.
- The optional Sembast adapter accepts a host-owned database handle and writes JSON. It has no encryption or authoritative new-store detection.

## New-store proof: fail closed

A key must never be provisioned merely because a file is absent, a database read returns null, a secure-store entry is missing, or an exception occurred.

The host storage bootstrap must produce an explicit, single-use `NewStoreAuthorization` only after all of the following are true under an exclusive create/initialization lock:

1. The host has resolved the canonical database identity and trusted tenant/store scope from authenticated application state.
2. The backend has performed an authoritative existence check using its own storage API. A permission error, I/O error, unavailable database, unknown schema, failed read, or inaccessible backup is `unknown`, never `new`.
3. The backend has atomically reserved/created a new store identity using an exclusive-create or transactional compare-and-set operation. A check-then-create sequence without a lock/CAS is not sufficient.
4. No existing database, prior bootstrap manifest, pending initialization journal, restored backup, or legacy POS outbox has been detected for that identity.
5. The host has generated a fresh random store UUID and bound the authorization to the canonical store identity, tenant scope, schema/bootstrap version, and one initialization attempt.
6. The authorization is short-lived, single-use, process-local, and cannot be reconstructed from untrusted persisted metadata or a caller-supplied boolean.

The authorization object is a capability, not a user-facing flag. Its constructor/factory must be inaccessible to ordinary POS UI and repositories. The native plugin must not trust tenant/store identity read back from an envelope as authorization.

If the backend cannot provide atomic reservation and reliable recovery semantics, M30's protocol cannot be safely implemented on that backend; stop and keep the store uninitialized.

## Bootstrap state machine

Use a durable host-owned bootstrap journal with these logical states:

| State | Meaning | Allowed next action |
|---|---|---|
| `uninitialized` | No store has been reserved; existence has not yet been proven | Inspect under exclusive lock |
| `existing` | Existing database/manifest/legacy data is present | Resolve only an existing compatible key; never provision |
| `unknown` | Any inspection, permission, I/O, backup or schema result is inconclusive | Fail closed; retry inspection or require recovery |
| `reserved_new` | Exclusive create has reserved a new store UUID and persisted a pending bootstrap intent | Provision only the key for this exact intent |
| `key_created_pending_commit` | Native key exists but the durable store manifest is not committed | Resume only the matching intent; do not create another key |
| `ready` | Store manifest and key reference metadata are committed and verified | Resolve existing key reference and open encrypted store |
| `recovery_required` | Journal/manifest/key state disagree, key is missing/invalidated, or restore is incomplete | Block POS writes; invoke explicit recovery |

Transitions must be monotonic and compare-and-set protected. A crash at any point must not cause the next launch to reinterpret an existing or partially initialized store as new.

### Provisioning protocol

1. Acquire the host's exclusive bootstrap lock and inspect database, manifest, journal, backups and legacy stores.
2. If any prior data or ambiguous evidence exists, enter `existing` or `unknown`; do not call native key creation.
3. Atomically reserve a new store UUID and persist a pending bootstrap intent before native key creation.
4. Call native `provisionKey` with the store UUID-derived opaque key ID, key version, and the one-use host authorization.
5. Native key creation must be idempotent only for the same exact pending intent. An existing alias/item with missing or conflicting metadata is a conflict and must fail closed, not be overwritten.
6. Persist the key ID/version and manifest using an atomic durable commit. The manifest must not contain key bytes.
7. Verify key resolution and a native encrypt/decrypt self-test using a disposable random challenge and trusted AAD. Do not persist the challenge or plaintext.
8. Commit `ready` only after the backend confirms the manifest/journal durability required by its contract.
9. Release the bootstrap lock and allow the encrypted snapshot adapter to open.

If key creation succeeds but manifest commit fails, keep the journal pending and block POS use. Resume only if the same store UUID and exact intent are proven. Never silently delete the orphaned key or start over with a different key; cleanup is a separately authorized recovery operation.

## Native key identity and scope

- Use an opaque stable key ID derived from a random store UUID plus a format-defined namespace; do not derive it from customer names, email, phone, tenant display names or other PII.
- Persist only key ID, key version, algorithm/profile ID and envelope metadata.
- Android should use a Keystore alias and iOS a Keychain item identifier, with access group and accessibility policy explicit in the host configuration.
- A key reference is not an authorization token. Resolve operations must verify that the requested store UUID/scope matches the trusted host context and committed manifest.
- Keep key version immutable for the lifetime of an envelope. Rotation and retirement remain separate migration milestones.
- Never pass raw key bytes or the M23 password string through Dart/native channel arguments.

## Existing data, restore and reinstall policy

| Condition | Required behavior |
|---|---|
| Existing POS database or outbox found | Do not provision. Require a separately designed migration or existing-key resolution path |
| Missing SecureStore/Keychain/Keystore entry for an existing manifest | `recovery_required`; preserve database and manifest |
| Android key invalidated or unavailable | Fail closed; preserve encrypted records |
| iOS Keychain item unavailable before first unlock | Report temporary key unavailability; do not create a replacement |
| Database restored without its matching key | Recovery required; do not open as an empty store |
| Key restored without matching database manifest | Quarantine/recovery; do not attach it to another store |
| App reinstall with surviving Keychain item or removed Android app Keystore key | Follow platform-specific tested behavior; never assume either outcome |
| Backup copied to another device | No automatic key recreation; use a separately approved recovery design |
| Legacy plaintext or legacy-password database detected | Keep read-only/recovery path; no implicit conversion or overwrite |

Before production, choose and test one explicit backup policy: (a) exclude the encrypted database from backup and document loss/recovery behavior, or (b) provide a tested backup/recovery mechanism that preserves confidentiality and binds restored data to its correct key. Do not claim that OS backup of the database also backs up Android Keystore keys.

## Platform compatibility gate

- **Android:** the repository delegates `minSdk` to `flutter.minSdkVersion`; M30 cannot confirm the resolved value without the actual Flutter SDK/toolchain. Before implementation, run the host build/configuration with the supported Flutter stable SDK and record the resolved minSdk. For Android API levels below the native Keystore AES-GCM baseline, return unsupported and fail closed; do not add software/Dart fallback. Test API-level and device variation, including Keystore unavailable/invalidated cases.
- **iOS:** the committed Runner target is iOS 13.0. Verify CryptoKit availability, plugin registration, Keychain accessibility, simulator and physical-device behavior on the actual deployment matrix. Do not claim Secure Enclave residency for symmetric AES keys.
- **Other platforms:** macOS, Windows, Linux and Web remain unsupported until separate provider and key-recovery reviews are completed.

A committed deployment target or a successful compile alone does not prove key persistence, non-exportability, backup behavior, or device compatibility.

## Required contract and tests before native implementation can be activated

### Host bootstrap conformance

- Existing database, empty existing database, legacy outbox, restored backup, missing manifest, malformed manifest and unknown schema never receive a new key.
- Permission denied, I/O error, locked database, unavailable secure storage and failed existence checks classify as `unknown`, not `new`.
- Two concurrent first launches cannot create two store UUIDs or two active keys.
- Process termination is injected after each bootstrap transition; restart resumes only the same intent or enters recovery.
- A key-create success followed by manifest-write failure does not trigger replacement-key generation.
- Replayed/expired/wrong-scope authorization is rejected.
- A conflicting alias/keychain item is not overwritten.

### Native provider conformance

- Android and iOS known-answer tests cover AES-256-GCM, 96-bit nonce, 128-bit tag and AAD with exact envelope encoding.
- Tamper tests cover ciphertext, nonce, tag and AAD; wrong-key, missing-key, unavailable-provider and malformed-input cases return stable sanitized errors.
- Instrumentation proves the native provider executed for every operation; tests fail if any Dart/software fallback is used.
- Key material never appears in Dart, logs, crash reports, analytics or test output.
- Restart, device lock/unlock, app reinstall, backup/restore and key invalidation behavior are tested on supported devices.

### Storage integration conformance

- The Sembast or successor adapter persists only the authenticated encrypted envelope, never plaintext snapshot fields.
- Failed encryption, authentication, codec validation or database transaction leaves the previous committed envelope unchanged.
- Close/reopen and process-kill tests recover the exact committed encrypted record.
- Unknown envelope versions and authentication failures preserve the original bytes for recovery.
- Backup policy is verified end-to-end, including key/data mismatch handling.

### Release gate

Do not activate production composition until all of the following are independently evidenced: package tests, formatter, dependency resolution, analyzer, Android build, iOS build, emulator/simulator tests, physical-device tests, native execution instrumentation, storage restart/crash tests, backup/restore drill and a focused security review. Report unavailable evidence explicitly; do not infer it from CI green.

## M30 non-goals

- No native plugin, MethodChannel, Kotlin or Swift implementation.
- No cryptography dependency or cipher implementation.
- No key generation, rotation, deletion, migration or persisted-data rewrite.
- No numeric Android minSdk claim; it remains unresolved until built with the supported Flutter SDK.
- No encrypted Sembast adapter or host activation.
- No approval for plaintext Sembast in production.

## Validation

M30 is source inspection and lifecycle design only. It confirms the Android app delegates minSdk to Flutter, iOS Runner targets 13.0, repository loading maps a missing snapshot to an empty outbox, M23 returns a Dart password string, and Sembast stores JSON. No Flutter SDK/toolchain, Android/iOS build, native test, device test, key operation, backup/restore drill or cryptographic validation was run.


## M31 follow-up

M31 has now introduced the optional pure-Dart contract package `alhambra_commerce_pos_crypto`. It defines opaque existing-key references, the exact AES-256-GCM profile, authenticated encrypt/decrypt operations, and sanitized failures. It deliberately does not expose key provisioning. The next implementation dependency is the host-side atomic bootstrap journal and single-use new-store authorization; native provider work remains gated on that capability and platform verification.
