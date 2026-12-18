# Commerce POS platform-neutral crypto contract M31

## Decision

M31 adds a pure-Dart, platform-neutral contract package for POS outbox authenticated encryption and opaque key references. It is an API boundary only. It does not implement cryptography, platform channels, native key storage, key provisioning, encrypted persistence or production composition.

Package: `packages/alhambra_commerce_pos_crypto`.

The package is optional and has no Flutter, database, plugin-runtime or cryptography dependency. POS domain and storage remain platform independent.

## Public contract

- `POSOutboxKeyReference`: non-secret opaque key ID and positive key version; no raw key bytes or platform alias.
- `POSOutboxCryptoCapabilities`: provider-reported platform and the exact reviewed AES-256-GCM profile (256-bit key, 96-bit nonce, 128-bit tag).
- `POSOutboxEncryptedPayload`: defensive-copy nonce, ciphertext and tag fields with strict nonce/tag/byte validation.
- `POSOutboxAead`: authenticated encrypt/decrypt operations only; caller supplies canonical AAD; provider generates the nonce internally.
- `POSOutboxKeyReferenceResolver`: resolves an existing key only.
- `POSOutboxCryptoException`: stable sanitized failure categories without raw platform exceptions or secret-bearing details.

## Deliberate lifecycle boundary

The contract has no `provisionKey`, `deleteKey`, `rotateKey` or plaintext fallback operation. M30 requires a host-only, single-use authorization derived from atomic new-store reservation and crash-safe bootstrap. Until that host capability exists and is tested, adding a callable key-creation method would create an unsafe API that any POS composition could invoke.

The existing M23 `SecureStore` password resolver is not a `POSOutboxKeyReference` and must not be adapted by passing its Dart String through a platform channel.

## Provider requirements

Any future Android/iOS implementation must:

- report actual native capability; unsupported platforms fail closed;
- use only AES-256-GCM with a fresh provider-generated 96-bit nonce and 128-bit tag;
- authenticate caller-supplied canonical AAD and return no plaintext before successful tag verification;
- keep key bytes outside Dart and platform-channel arguments;
- return sanitized stable errors; never log plaintext, key bytes or raw platform exceptions;
- provide instrumentation proving native execution and tests that fail if any software/Dart fallback is selected;
- preserve the prior committed storage envelope on crypto or persistence failure.

No provider is implemented or approved by M31.

## Integration boundaries

- POS domain owns business state and serialization, not encryption.
- POS storage owns snapshot persistence contracts, not key lifecycle.
- This package owns the platform-neutral crypto API only.
- A future optional Flutter plugin may implement this API for Android and iOS.
- Host composition owns trusted tenant/store scope, AAD construction, bootstrap authorization, key reference persistence and backup/restore policy.

Do not put MethodChannel, Android Keystore, Keychain or CryptoKit dependencies in POS domain/application code.

## Tests and validation

Package tests cover key-reference validation/equality, the exact algorithm parameter profile, defensive byte-array copying, nonce/tag/byte validation and sanitized error representation.

No cipher known-answer tests, native provider tests, Flutter integration, key operations, host bootstrap implementation, Android/iOS build, physical-device test or encrypted storage integration is included. Those remain mandatory before production activation.

## Next milestone

M32 should implement the host-side atomic bootstrap journal and single-use new-store authorization contract, with crash/replay/concurrency tests. Native provider implementation should follow only after the host can prove the M30 lifecycle invariants and the supported Flutter toolchain resolves platform compatibility.
