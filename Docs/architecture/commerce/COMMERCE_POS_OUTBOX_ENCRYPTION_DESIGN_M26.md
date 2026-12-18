# Commerce POS outbox encryption design and activation gate M26

## Decision

M26 is a source-backed security design and production-readiness gate. It does **not** add encryption code, select a cryptographic package, change persisted data, rotate keys, or activate Sembast in the host.

The current repository does not yet contain a verified, directly declared, production-ready authenticated-encryption implementation for the POS snapshot adapter. The presence of transitive `crypto` or `pointycastle` packages in the application lockfile is not sufficient evidence: POS packages do not directly own a reviewed encryption dependency or a tested envelope contract. The legacy `ky_security` encryption files are not suitable as a POS implementation: they are outside the POS package boundary, contain incomplete/unverified API usage, and do not establish nonce lifecycle, authenticated metadata, compatibility, or platform acceptance.

**Keep `alhambra_commerce_pos_sembast` opt-in and do not persist production sales/customer data through its plaintext adapter.** M23's SecureStore resolver protects key material only; it is not a data-encryption layer.

## Source findings

The audit inspected:

- `packages/alhambra_commerce_pos_sembast`: writes a JSON-compatible map to one Sembast record in a transaction; it stores plaintext.
- `packages/alhambra_data_secure`: wraps `flutter_secure_storage` for the shared `SecureStore` contract; it reads/writes key strings but does not encrypt database records.
- `packages/alhambra_data_sembast`: JSON-serializes values to ordinary Sembast records; no encryption layer is present.
- `modules/commerce/point_of_sales/order/repositories/secure_store_pos_outbox_key_provider.dart`: resolves the existing key identifier and fails closed for missing/empty key material; no encrypt/decrypt operation occurs here.
- `modules/security/ky_security`: contains legacy/incomplete encryption code and must not be treated as an approved reusable cryptographic service without a separate audit and remediation.
- `alhambra/pubspec.lock`: contains transitive crypto-related packages, but this does not establish an intentionally selected, directly declared POS encryption dependency or a stable application-level envelope API.

## Required architecture

Keep these responsibilities separate:

1. **Key provider:** resolves opaque key material by a stable key ID/version from host-managed platform secure storage. It must not silently create a replacement for an existing database.
2. **Authenticated cipher:** a small, engine-neutral port owned by a dedicated storage/security boundary. It accepts plaintext bytes, key material and authenticated associated data (AAD), and returns ciphertext plus the nonce and authentication tag according to the selected library's documented format.
3. **Envelope codec:** owns a versioned, canonical binary/text envelope. It records format version, algorithm identifier, key ID/version, nonce, ciphertext and tag. It must reject unknown versions/algorithms and malformed lengths before database mutation.
4. **Sembast adapter:** persists only the encoded encrypted envelope. It must never pass a plaintext snapshot map to Sembast. Database transaction and replacement behavior remain the adapter's responsibility.
5. **Host composition:** owns database path/lifecycle, tenant/store/device scope, key provisioning, secure-storage configuration, backup/restore and recovery UX.

Use an established authenticated-encryption mode/library with explicit nonce requirements and integrity verification. Do not design a custom cipher, reuse a fixed IV, rely on unauthenticated AES-CBC/CTR, or infer authenticated encryption from an algorithm name. The final package and algorithm must be selected only after a dependency/security review and target-platform compatibility check.

### Associated data

Authenticate stable, non-secret context such as:

- envelope format identifier and version;
- POS outbox record identity;
- tenant/store scope identifier supplied by trusted host composition;
- key identifier/version.

AAD must be reconstructed identically on read. Scope values must come from trusted host context, not be accepted as authorization from the stored record or arbitrary caller input. Do not bind volatile values that legitimately change between writes unless the protocol explicitly supports them.

### Nonce and key rules

- Use the selected library's cryptographically secure nonce generation requirements exactly.
- Never reuse a nonce with the same key where the selected mode forbids it.
- Do not derive nonces from timestamps, counters without durable uniqueness, record IDs, or random values of insufficient length.
- Keep key bytes out of logs, diagnostics, fixtures, crash reports and serialized metadata.
- Store only key ID/version in the envelope; key bytes remain in the host secure store.
- Missing key, unsupported key version, wrong key and authentication failure must fail closed and preserve the original encrypted record.
- Rotation is a separate migration. Retain old-key read capability until every record is verified under the new key and rollback window closes.

## Proposed envelope contract (design only)

The final representation must be versioned and canonical. The following logical fields are required; this is not a committed wire format:

| Field | Purpose |
|---|---|
| `format` | Stable envelope identifier, e.g. POS outbox encrypted snapshot |
| `version` | Envelope schema version |
| `algorithm` | Exact reviewed algorithm identifier |
| `keyId` | Non-secret key lookup identifier |
| `keyVersion` | Explicit key generation/version |
| `nonce` | Per-encryption nonce/IV in canonical encoding |
| `ciphertext` | Encrypted serialized snapshot bytes |
| `tag` | Authentication tag if not included in ciphertext by the library |

Do not copy this table into production code as an assumed algorithm or encoding. The selected library's API and format determine whether tag is a separate field or combined with ciphertext.

## Required failure behavior

| Condition | Required behavior |
|---|---|
| No stored record | Return no snapshot; allow normal first-run initialization only when host policy confirms a genuinely new store |
| Missing key for an existing record | Fail closed; preserve bytes; surface recovery-required state |
| Wrong key / authentication failure | Fail closed; preserve bytes; never reset the outbox |
| Unknown envelope version/algorithm | Reject without rewriting or deleting the record |
| Malformed envelope / invalid nonce or tag | Reject without rewriting or deleting the record |
| Decrypted bytes are invalid JSON or unknown POS schema | Preserve original encrypted envelope and report corruption/incompatibility |
| Database write failure | Keep previous committed encrypted envelope readable |
| Backup restore without matching key | Report unrecoverable key mismatch; never generate a new key and overwrite data |

Errors surfaced to UI/logging must use stable sanitized codes. Never include plaintext order/customer content, key bytes, nonce/ciphertext dumps or raw secret-bearing exceptions.

## M27 implementation acceptance plan

Before writing the encrypted adapter:

1. Select one maintained Dart-compatible authenticated-encryption package and verify its official API, maintenance status, algorithm support, nonce rules, tag handling and supported Dart/Flutter versions.
2. Declare it directly in the dedicated encryption package; do not depend on transitive lockfile entries or legacy feature modules.
3. Implement a minimal cipher port and versioned envelope codec with deterministic serialization and explicit key ID/version.
4. Add unit tests for roundtrip, unique nonce generation, wrong key, missing key, tampered ciphertext, altered AAD/scope, malformed envelope, unknown version/algorithm and unsupported plaintext schema.
5. Add a file-backed Sembast test that scans persisted database bytes and proves no known plaintext marker/order field is present. Treat this as a leakage regression test, not a formal cryptographic proof.
6. Verify failed encryption/decryption and failed writes preserve the previous committed record.
7. Add key-version read compatibility and a separate, non-destructive rotation/migration protocol only after backup/restore is specified.
8. Add Flutter integration tests using real secure storage and file-backed Sembast on Android and iOS, including close/reopen and process interruption where the test harness permits.
9. Run dependency resolution, formatter, analyzer and package tests; record CI and physical-device evidence separately.
10. Keep the adapter out of the standalone host's default runtime dependency graph until every required gate passes.

## Production activation checklist

- [ ] Cryptographic dependency and algorithm reviewed and directly declared.
- [ ] Versioned authenticated envelope implemented.
- [ ] AAD binds record and trusted tenant/store scope.
- [ ] Nonce uniqueness policy verified and tested.
- [ ] Missing/wrong key and tamper cases fail closed.
- [ ] Plaintext leakage regression test passes.
- [ ] Atomic replacement and failure preservation verified.
- [ ] Backup/restore and key recovery procedure tested.
- [ ] Android secure-storage + Sembast integration passes.
- [ ] iOS secure-storage + Sembast integration passes.
- [ ] Restart/process-interruption recovery evidence recorded.
- [ ] Host rollout, rollback and old-key compatibility documented.

## Validation and limitations

This milestone records a source audit and implementation design only. It does not run Dart/Flutter tests, dependency resolution, static analysis, security review by an independent cryptographer, Android/iOS device tests, backup drills or production deployment inspection. No encryption guarantee or production approval is claimed.
