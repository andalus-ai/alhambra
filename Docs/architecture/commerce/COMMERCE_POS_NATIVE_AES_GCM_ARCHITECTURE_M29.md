# Commerce POS native AES-GCM architecture feasibility M29

## Decision

M29 establishes the platform boundary and key-lifecycle decision for a future native-only POS outbox encryption adapter. **It does not implement or approve a production cipher.** The current host has native entry points but no Alhambra-owned cryptography plugin, no native POS key lifecycle and no proven encrypted Sembast composition. The safe next step is a separately packaged optional Flutter plugin with a narrow Dart contract and Android/iOS implementations, subject to the gates below.

Do not add a MethodChannel directly to POS domain/application code, modify the existing host `MainActivity` / `AppDelegate` for POS-specific logic, or add crypto code to the generic security feature modules. Do not activate plaintext Sembast for production data.

## Source-backed host baseline

Reviewed on the current `main` tree after M28 merge:

- `alhambra/android/app/src/main/kotlin/com/example/andalus_ide_flutter/MainActivity.kt` is an otherwise empty `FlutterActivity` subclass.
- `alhambra/ios/Runner/AppDelegate.swift` delegates Flutter plugin registration to `GeneratedPluginRegistrant`; it contains no POS-specific platform channel.
- `alhambra/android/settings.gradle.kts` currently declares Android Gradle Plugin `9.0.1` and Kotlin Android plugin `2.3.20`.
- `alhambra/android/gradle/wrapper/gradle-wrapper.properties` uses Gradle `9.1.0`.
- `alhambra/android/app/build.gradle.kts` takes `minSdk` from Flutter's `flutter.minSdkVersion`; the concrete resolved value was not available from this source file.
- `alhambra/ios/Runner.xcodeproj/project.pbxproj` sets `IPHONEOS_DEPLOYMENT_TARGET = 13.0` and Swift `5.0`.
- `modules/commerce/point_of_sales/order/repositories/order_save_outbox_repository.dart` defines a Dart password resolver returning a String. M23's SecureStore adapter reads a host-stored string; it is not a native non-exportable key handle.
- `packages/alhambra_commerce_pos_sembast` is an optional adapter that writes a JSON map. It does not encrypt.

These facts describe the inspected repository baseline, not a successful Android/iOS build or runtime capability test.

## Recommended package boundary

Create a dedicated optional package only after the key lifecycle is agreed:

- Proposed package: `packages/alhambra_commerce_pos_crypto_platform`.
- Dart public entry point owns a small `POSOutboxAead` contract and an explicit provider-availability result.
- The package owns a federated Flutter plugin implementation (or a single Flutter plugin with platform implementations) for Android and iOS.
- POS domain and storage packages remain engine/platform independent.
- POS repository orchestration depends on the AEAD port, not MethodChannel, Android, Swift, CryptoKit, Keychain or Android Keystore APIs.
- Host composition selects the native provider explicitly. Missing plugin, unsupported platform, missing key, unavailable native capability or platform-channel failure is an error; there is no fallback.
- Keep Windows, Linux, macOS and Web unsupported until each has a separately reviewed provider. Do not route them to a Dart cipher or plaintext adapter.

The package must be optional so non-POS products and products that do not ship POS do not acquire native crypto dependencies.

## Native implementation target

### Android

Use the platform JCA authenticated-encryption primitive `AES/GCM/NoPadding` and Android Keystore-managed AES keys. Use an explicit 96-bit nonce policy, a 128-bit authentication tag, caller-supplied AAD, and strict validation of key/nonce/tag lengths. Treat authentication failure as a distinct sanitized failure and never return unauthenticated plaintext.

For Keystore-generated AES keys, the intended baseline is Android API 23 or later. The current app Gradle file delegates `minSdk` to Flutter, so M30 must verify the resolved minimum and choose one of two explicit policies:

1. Raise the POS-enabled host's minimum to API 23 in a separately reviewed compatibility decision; or
2. Return `unsupported_platform` below API 23 and fail closed.

Do not add a software-key or Dart fallback for older Android devices. Do not assume a successful compile proves Keystore-backed key generation works on every device; test supported Android versions and hardware/software-backed Keystore behavior.

### iOS

Use Apple's CryptoKit `AES.GCM` API with a 256-bit symmetric key and Keychain-backed key material. Bind the keychain item to the app's access group/accessibility policy and define behavior for device restore, reinstall, passcode changes and unavailable-before-first-unlock states. The app's current iOS deployment target is 13.0, which is the minimum baseline to verify for CryptoKit integration.

Do not claim that CryptoKit AES keys are Secure Enclave-resident: the proposed symmetric key is Keychain-backed and used by CryptoKit in process. A Secure Enclave-backed asymmetric wrapping design would be a different architecture and is not part of M29.

### Shared wire behavior

The Dart/native boundary may carry plaintext bytes, ciphertext, nonce, AAD and a non-secret key reference. It must never return key bytes to Dart or log plaintext, AAD scope values, key references that expose tenant identity, nonce/ciphertext dumps or raw platform exceptions.

The plugin must expose only authenticated encryption/decryption. It must not expose arbitrary cipher modes, padding controls or generic cryptographic primitives.

## Key lifecycle correction: M23 password resolver is not the native key API

The current `POSOrderSaveOutboxEncryptionKeyProvider.resolvePassword()` contract returns a String and M23 reads it from `SecureStore`. Passing that value through a channel would expose the key/password to Dart and native plugin arguments, and would not use Android Keystore non-exportable key semantics. It must not be silently repurposed as a native key handle.

For a native-only provider, define a separate host-facing key-reference contract:

- `resolveExistingKeyReference(keyId, keyVersion)` — resolves an already provisioned platform key; never creates one.
- `provisionKeyForConfirmedNewStore(keyId, keyVersion)` — creates a new platform key only after the host proves the database is genuinely new and no prior encrypted data exists.
- `retireKeyReference(...)` — available only in a separately designed rotation/retirement workflow; not part of initial activation.

Android references an Android Keystore alias; iOS references a Keychain item identifier. The persisted envelope stores only a non-secret key ID/version. The host owns tenant/store binding and must not accept a key reference or scope as authorization merely because it came from a stored record.

This is a new key model. It does not migrate the M23 password string, the deprecated embedded password or any existing LocalDB encryption key. Existing installations require a separate backup/read-back/rollback migration design. No key is generated or rotated in M29.

## Proposed native API contract (logical only; not yet a public API)

| Operation | Inputs | Output | Required behavior |
|---|---|---|---|
| `capabilities` | none | supported platform, algorithm ID, key sizes, tag/nonce policy | report actual native implementation only; never claim fallback support |
| `provisionKey` | key ID, version, host confirmation token/intent | opaque key reference metadata | only for confirmed new store; idempotent conflict is an error |
| `encrypt` | key reference, plaintext bytes, AAD | ciphertext, nonce, tag (or documented combined representation) | fresh nonce; AES-GCM only; authenticated AAD |
| `decrypt` | key reference, ciphertext, nonce, tag, AAD | plaintext bytes | return plaintext only after tag verification |
| `deleteKey` | key reference, explicit retirement authorization | result | not available to ordinary POS flows; preserve data until migration is verified |

The final Dart API should use typed immutable request/result objects, bounded input sizes, stable sanitized error codes and a versioned envelope codec. Do not ship this table as an implementation contract without a separate API review.

## Envelope and AAD requirements

Keep the M26 envelope responsibilities and do not invent a wire format in the platform plugin. The eventual versioned envelope must identify:

- envelope format and version;
- algorithm identifier (one exact AES-GCM profile);
- key ID and key version;
- nonce;
- ciphertext and authentication tag (or one canonical combined field).

AAD must bind the stable envelope identifier/version, POS outbox record identity, key ID/version and trusted tenant/store scope. The host supplies trusted scope from authenticated composition; the stored envelope is not an authority source. AAD must be byte-for-byte canonical and reconstructed identically on read.

The plugin must use a cryptographically secure fresh 96-bit nonce per encryption under the selected AES-GCM profile and enforce a documented per-key usage/rotation budget. Never use timestamps, order IDs, counters without durable uniqueness, fixed nonces or caller-selected nonces in normal production writes.

## Failure contract

| Failure | Required result |
|---|---|
| Native plugin absent / platform unsupported | `unsupported_platform`; no fallback |
| Key reference missing or unavailable | `key_unavailable`; preserve stored envelope |
| Unknown key ID/version | `unsupported_key_version`; preserve stored envelope |
| Invalid nonce/tag/envelope | `invalid_envelope`; no database mutation |
| Wrong key or altered ciphertext/AAD/tag | `authentication_failed`; no plaintext returned and no database mutation |
| Platform API / Keystore / Keychain error | sanitized `crypto_unavailable` or stable specific code; no fallback |
| Encryption failure before write | previous committed envelope remains intact |
| Database transaction failure | previous committed envelope remains intact |
| Decrypted bytes fail POS codec/schema validation | preserve original encrypted envelope; report corruption/incompatibility |
| App reinstall/restore loses key reference | recovery-required; never generate a replacement key and overwrite data |

Raw native exceptions and secret-bearing values must not escape into UI or logs.

## Required M30 implementation/test gates

1. Agree and document the native key lifecycle and how new-store confirmation is derived from authoritative host storage state.
2. Pin the supported Android API range and resolve Flutter's actual `minSdk`; verify iOS 13+ integration.
3. Implement the optional platform package without editing the standalone app's native entrypoints for POS-specific behavior.
4. Add native known-answer tests for AES-GCM on Android and iOS, including 96-bit nonce, 128-bit tag, AAD and exact output encoding.
5. Add tamper tests for ciphertext, tag, nonce and AAD; wrong key; missing key; unsupported platform; missing plugin; Keystore/Keychain unavailable; app restart and device restore behavior.
6. Add instrumentation that proves every operation used the native implementation. Tests must fail if a Dart/software fallback executes.
7. Add Flutter contract tests for typed errors, malformed inputs, size limits and plugin registration.
8. Add file-backed Sembast integration tests proving ciphertext-only persistence, atomic replacement, previous-record preservation and close/reopen recovery.
9. Verify backup/restore and key-loss handling before deciding whether the database file is excluded from cloud/device backup or backed up with a tested key recovery process.
10. Run formatter, dependency resolution, analyzer, Android/iOS builds, CI and supported-device tests. Report each independently.
11. Keep the package optional and the plaintext Sembast adapter out of production host composition until every gate is satisfied.

## M29 non-goals

- No AES/GCM implementation or custom cryptographic primitive.
- No native MethodChannel, Kotlin, Swift or Objective-C source added.
- No dependency or Android/iOS project configuration changed.
- No key provisioning, migration, rotation, deletion or data rewrite.
- No encrypted Sembast adapter and no host activation.
- No desktop/web provider selection.
- No claim of runtime, device, backup/restore or security-audit success.

## Validation and limitations

M29 is a source-backed architecture and key-lifecycle feasibility milestone. The host entrypoints, Gradle/Kotlin versions, iOS deployment target, POS password resolver and Sembast adapter were inspected. No Android/iOS toolchain build, physical-device test, cryptographic test vector, plugin implementation or backup/restore drill was run. The architecture is a proposed direction, not a production security approval.
