# Commerce POS native AES-GCM feasibility M28

## Decision

**M28 is a no-go for selecting `cryptography_plus` 3.0.0 / `cryptography_flutter_plus` 3.2.0 as the POS production encryption provider.** The native plugin is a useful research candidate, but its public Flutter API does not provide the strict native-only, no-fallback execution guarantee required by the POS outbox. No runtime dependency, cipher implementation, encrypted storage adapter, key operation, persisted-format change or host activation is introduced.

This is a bounded feasibility decision based on source inspection, not a claim that every native AES-GCM implementation is vulnerable. Keep the M25 Sembast adapter plaintext-only and prohibited for production sales/customer data.

## Exact source reviewed

Repository: [emz-hanauer/dart-cryptography](https://github.com/emz-hanauer/dart-cryptography)

- Repository default branch tree at review: `6cf78697e84ada6e4ab64c24adbc63519e023372`.
- `cryptography_flutter_plus` package manifest identifies version `3.2.0`, Flutter `^3.24.0`, Dart `^3.5.0`, and dependency `cryptography_plus: ^3.0.0`.
- `lib/src/flutter/flutter_aes_gcm.dart` blob: `4a0eb8b3b834ad63c5de4ff45af16387e34fb749`.
- `lib/src/flutter/flutter_cipher.dart` blob: `a5cd925e974421ab4956ca2638568b1e64fe1eb0`.
- `lib/src/cryptography_channel_policy.dart` blob: `899cf187c6b8975fe6b0beb744f7c1a6e821cf14`.
- `lib/src/_internal.dart` blob: `97812ede6ca8428b43d69c2b25c6e50a20d6ec47`.
- `README.md` and `CHANGELOG.md` were also inspected at the same repository tree.

These are upstream source observations; this is not an independent cryptographic code audit or a test of the published archive.

## Blocking implementation findings

### 1. Native execution is not guaranteed

`FlutterAesGcm` defaults its fallback to `BackgroundAesGcm`. The shared `FlutterCipherMixin` calls the plugin only when all platform, plugin-presence and channel-policy conditions match. Otherwise it directly invokes the fallback. If a native call throws `UnsupportedError`, the implementation also invokes the fallback when one is configured.

The default channel policy has `minLength: 2000`. Therefore payloads shorter than 2,000 bytes are intentionally processed by the fallback, even on a platform where the plugin exists. POS outbox snapshots can be smaller than this threshold, so merely constructing `FlutterAesGcm` does not establish native-only execution.

### 2. Platform coverage is not a uniform native AES-GCM guarantee

The AES-GCM implementation reports support for Android only when the key is not 192-bit, and for Apple platforms (iOS/macOS). Its source retains a TODO describing Android performance and truncated-output concerns for 192-bit keys. Windows/Linux use the background fallback; web is excluded from the plugin path. Unsupported cases can therefore take a Dart/background implementation unless the caller supplies no fallback and controls every selection path.

The plugin README explicitly describes fallback behavior. The package's cross-platform availability must not be interpreted as proof that every platform executes the native implementation.

### 3. A native-only composition is not exposed as a verified POS-ready contract

Although the API accepts a nullable fallback, the standard constructor installs a fallback by default. Setting `fallback: null` appears to be a possible fail-closed configuration for unsupported paths, but this alone does not prove that all POS operations use the intended native implementation: channel policy, plugin registration, platform support, method-channel errors and small-payload routing still need controlled tests and verified behavior. No Alhambra-specific wrapper or test currently proves this invariant.

Do not work around this by copying upstream internals, relying on undocumented implementation details, or introducing a custom cipher/channel implementation.

### 4. Public issue reports remain unresolved, but their version scope must be stated accurately

The fork's public issues #12, #13 and #14 remain open at review time. Issue #12 reports an AES-GCM counter-overflow defect tested against fork version 2.7.1 and explicitly notes that 12-byte nonces do not trigger that reported overflow. Issues #13/#14 report IV-authentication omissions in the library's CBC/CTR+HMAC modes, also tested against 2.7.1. These reports are important unresolved upstream signals, but they do **not**, by themselves, establish that the exact 3.0.0 release or the native Android/iOS AES-GCM provider has the same defect.

M28 did not establish a maintainer resolution, exact 3.0.0 regression result, native-provider known-answer evidence or an independent audit. CBC/CTR+HMAC must not be used as a workaround.

## M28 platform disposition

| Target | Observed package path | M28 disposition |
|---|---|---|
| Android | Native plugin path is conditionally selected; 192-bit keys are excluded; small payloads and unsupported cases can use fallback | Not approved |
| iOS | Native plugin path is conditionally selected; small payloads and unsupported cases can use fallback | Not approved |
| macOS | Native plugin path is conditionally selected; small payloads and unsupported cases can use fallback | Not approved |
| Windows/Linux | Background/Dart fallback path | Not approved |
| Web | Flutter plugin path is excluded; fallback behavior applies | Not approved |

No platform is approved for production POS outbox encryption in M28. This is a POS-specific release gate, not a statement that the package is unusable for every other application.

## Required next evidence

Before reconsidering this candidate:

1. Pin and inspect the exact published package archives and source commits for both packages; record checksums and license metadata.
2. Obtain upstream issue resolution or independently run the reported regression vectors against the exact release and each provider path. Separate Dart fallback results from native-provider results.
3. Prove native provider selection for Android and iOS with instrumentation or a test seam that cannot pass when fallback executes. Include payloads below, at and above the default channel threshold.
4. Prove missing-plugin, unsupported-algorithm, unsupported-key-size, channel failure and native authentication failure behavior. No fallback is permitted for POS.
5. Verify 96-bit nonce handling, caller-supplied AAD on encrypt/decrypt, tag verification and error propagation with standard known-answer and tamper vectors.
6. Verify Android/iOS native registration and integration on the supported Flutter stable toolchain and physical devices. Test app restart and upgrade behavior.
7. Review key extraction and lifecycle: POS key material must remain host-provisioned through the SecureStore port; do not generate or rotate keys as part of encryption initialization.
8. Only after provider approval, implement the separate envelope/cipher/storage adapters and prove file-backed Sembast stores ciphertext only, preserves the previous record on failure, and passes backup/restore and crash-recovery drills.
9. Evaluate desktop and web as separate provider decisions. Do not silently reuse the mobile fallback or enable plaintext persistence.

## Architecture and activation remain unchanged

- `alhambra_commerce_pos_domain` owns outbox state and the v1 snapshot codec.
- `alhambra_commerce_pos_storage` owns the engine-neutral snapshot-store contract.
- `alhambra_commerce_pos_sembast` remains an optional plaintext adapter spike only.
- `SecureStorePOSOrderSaveOutboxEncryptionKeyProvider` resolves host-provisioned key material; it does not encrypt snapshots.
- Do not add `cryptography_plus`, `cryptography_flutter_plus`, PointyCastle or a native bridge to POS runtime dependencies in this milestone.
- Do not add custom cryptographic primitives or copy upstream plugin internals into Alhambra.
- Missing provider/key, unsupported platform, authentication failure or unknown envelope must fail closed and preserve the previous persisted record.
- No schema, key, backup, migration, rotation or host-composition change is authorized.

## Validation and limitations

M28 is a GitHub source-inspection and documentation milestone. The upstream source files and package metadata were inspected, but no dependency was installed, no Dart/Flutter command was run, no Android/iOS build or device test was run, and no cryptographic code audit was performed. The findings above must not be represented as runtime test results or a security certification.
