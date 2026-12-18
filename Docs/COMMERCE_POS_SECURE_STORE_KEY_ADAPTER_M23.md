# Commerce POS secure-store key adapter M23

## Outcome

M23 adds a concrete adapter from Alhambra's platform-neutral `SecureStore`
contract to the POS outbox encryption-key resolver.

- `SecureStorePOSOrderSaveOutboxEncryptionKeyProvider` reads one stable,
  versioned secure-store entry.
- Missing and empty values fail closed. The adapter never generates a key,
  falls back to the embedded legacy password, rotates a key, or mutates a
  database.
- The standalone Flutter host declares dependencies on `alhambra_data` and
  `alhambra_data_secure`, so it can compose the existing
  `FlutterSecureStoreAdapter` without coupling the POS module to a concrete
  platform plugin.

## Host composition

The host must provision the exact existing database key before enabling this
resolver. The secure-store entry identifier is:

`alhambra.commerce.pos.outbox.encryption_key.v1`

A host composition can construct
`FlutterSecureStoreAdapter` and inject it into
`SecureStorePOSOrderSaveOutboxEncryptionKeyProvider`, then override
`posOrderSaveOutboxEncryptionKeyProvider` with that resolver.

Provisioning is deliberately not automated. A missing secure-store value does
not prove that the database is new; generating a replacement key could make
existing data inaccessible.

## Explicit limits

This milestone completes key retrieval composition only. It does not:

- implement an encrypted POS snapshot database adapter;
- prove the encryption algorithm or database format used by the historical
  external LocalDB implementation;
- migrate the embedded legacy key into secure storage;
- rotate/re-key an existing database;
- provide backup, restore, atomic migration or crash-recovery guarantees.

The generic `Sqlite3LocalStore` remains plaintext JSON storage, and the
current `alhambra_data_secure` adapter protects key material at rest but does
not encrypt database contents. Do not combine these components and label the
result an encrypted database.

## Tests and validation

Added host tests verify provisioned-key retrieval, preservation of the stored
value, and fail-closed behavior for missing/empty entries. These are contract
tests using `InMemorySecureStore`; they do not exercise platform keychain or
keystore behavior.

Dart format, dependency resolution, analyzer, Flutter tests and physical-device
secure-storage checks were not executed in this GitHub editing session. CI
must validate the host dependency graph. Android, iOS, desktop and web secure
storage behavior must be checked against the actual deployment targets before
production use.
