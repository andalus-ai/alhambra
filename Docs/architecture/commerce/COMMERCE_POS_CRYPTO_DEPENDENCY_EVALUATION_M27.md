# Commerce POS outbox cryptography dependency evaluation M27

## Decision

**No cryptographic dependency is approved for the POS outbox in M27.** Do not implement or activate encrypted Sembast persistence in this milestone. The candidate audit found unresolved security reports and insufficient evidence to sign off a package/version for production order data.

This is a deliberate security gate, not a delivery failure. A cryptographic implementation should not be introduced merely because a package exposes AES-GCM or has recent releases. We need a reviewed implementation, reproducible test evidence for the exact pinned version, and a supported platform strategy.

## Scope inspected

The evaluation compared the following public Dart/Flutter candidates and current repository state:

- `cryptography` / `cryptography_flutter` (dint-dev).
- `cryptography_plus` / `cryptography_flutter_plus` (emz-hanauer fork).
- `pointycastle` 4.0.0.
- Existing Alhambra `ky_security` and `ky_face` encryption code.
- The M25 Sembast adapter and M23 SecureStore key resolver.

The host app's lockfile contains transitive `crypto` and `pointycastle` packages. Neither is currently declared as the POS adapter's direct authenticated-encryption dependency.

## Candidate evaluation

| Candidate | Positive evidence | Blocking evidence | M27 decision |
|---|---|---|---|
| `cryptography` 2.9.0 + `cryptography_flutter` 2.3.4 | High usage; Apache-2.0; AES-GCM; Flutter plugin uses Android/iOS native APIs; pure-Dart fallback exists | Public upstream issue #224 records unresolved security concerns, including related AES-GCM and AES-CBC/CTR+HMAC reports; issue tracker also lists AES-GCM counter handling (#234). Exact version remediation and test vectors have not been independently verified for Alhambra | Not approved |
| `cryptography_plus` 3.0.0 + `cryptography_flutter_plus` 3.2.0 | Active fork; latest Flutter plugin release adds recent Android build integration; AES-GCM can use native platform APIs | Fork issue #12 reports incorrect AES-GCM ciphertext in the Dart implementation; #13/#14 report authentication bypass in legacy CBC/CTR+HMAC constructions. The issues remain open in the repository audit and the exact 3.0.0 crypto implementation has not been shown to remediate the relevant behavior. Plugin fallback behavior also needs exact platform verification | Not approved |
| `pointycastle` 4.0.0 | Bouncy Castle-derived primitives; includes GCM/AEAD primitives; broad algorithm coverage | Low-level API places nonce, AAD, tag, parameter and error-handling responsibilities on the caller; published 4.0.0 is old relative to this review and no directly relevant maintained Flutter-native integration or POS-ready envelope API is established | Not approved |
| Existing `ky_security` / `ky_face` | Already present in repository | Legacy examples generate/reuse IVs incorrectly, auto-create keys, use weak time-derived key material or XOR, and do not provide a trustworthy POS AEAD abstraction. Must not be reused as-is | Rejected |

### Public security evidence

The original `dint-dev/cryptography` issue #224 states that the reporter believes the same vulnerabilities also affect that project because the relevant code had not changed. The linked fork reports describe:

- AES-GCM counter overflow producing incorrect ciphertext for certain non-96-bit nonce cases (#12).
- AES-CTR with HMAC failing to authenticate the IV (#14).
- AES-CBC with HMAC failing to authenticate the IV (#13).

The issues are not treated as proof that every current version/platform/provider is exploitable. They are treated as unresolved blockers because M27 has not produced a reviewed fix, exact-version regression evidence or a security maintainer's resolution. Do not use CBC/CTR+HMAC modes as a workaround.

The Flutter plugin's use of native Android/iOS AES-GCM is a useful candidate direction, but it does not by itself approve the package: exact implementation selection, fallback behavior, supported platforms and test vectors must be verified. Do not silently fall back to an unapproved pure-Dart implementation.

## Platform strategy

Alhambra is mobile-first but must retain desktop and web options. A future implementation must make the crypto provider explicit at composition time:

- Android/iOS: a reviewed native AES-GCM provider may be considered after exact plugin source and integration tests pass.
- Desktop/web: require a separately reviewed implementation/provider with equivalent authenticated-encryption behavior. Do not infer safety from the package's cross-platform label.
- If a platform has no approved provider, encrypted POS outbox persistence must fail closed on that platform. It must not fall back to plaintext or an unreviewed cipher.

Use one stable envelope format independent of the provider, but include a strict algorithm/provider identifier and format version. A provider must never reinterpret an unknown algorithm identifier.

## Required evidence before dependency approval

1. Pin the exact package versions and source commit(s); review the actual implementation used by each supported platform.
2. Obtain resolution or a documented maintainer response for relevant security reports, or independently verify fixes against the reported regression vectors and exact package release.
3. Verify AES-GCM nonce size and uniqueness policy. Prefer the documented 96-bit nonce path; enforce a conservative maximum snapshot size and never accept arbitrary nonce lengths from persisted input.
4. Verify authenticated associated data is passed through both encrypt and decrypt and that tag validation failures are propagated, not swallowed.
5. Confirm Android and iOS native provider selection with integration tests; prove no silent fallback to an unapproved provider.
6. Verify desktop/web provider behavior independently or disable encrypted POS persistence there until a provider is approved.
7. Add standard known-answer vectors plus tampered ciphertext, tag, nonce and AAD tests.
8. Add file-backed Sembast tests proving only envelope ciphertext is persisted and the previous record survives failures.
9. Run dependency resolution, formatting, analyzer, unit tests and Android/iOS integration tests on the repository's supported Flutter stable toolchain.
10. Record a security review and backup/restore recovery drill before enabling the adapter in the host.

## Architecture remains unchanged

- `alhambra_commerce_pos_domain` continues to own outbox state and v1 codec.
- `alhambra_commerce_pos_storage` remains engine-neutral.
- `alhambra_commerce_pos_sembast` remains an optional plaintext storage spike and must not be used for production sales/customer data.
- `SecureStorePOSOrderSaveOutboxEncryptionKeyProvider` remains a key resolver only; it does not encrypt records.
- No crypto dependency is added to the host or Sembast adapter in M27.
- No key provisioning, key generation, re-key, rotation, migration or persisted schema change occurs.

## Next milestone M28

M28 should perform a focused proof-of-concept only after a candidate passes the security gate above. If no package is approved, continue the provider evaluation or consider a small platform-native bridge backed by a reviewed platform API and test vectors. Do not write custom cryptographic primitives. The production adapter stays gated.

## Validation

This is a source/dependency evaluation and documentation milestone. It does not implement encryption, run package tests, perform a cryptographic code audit, run Android/iOS devices, or establish production security. No cryptographic approval is claimed.
