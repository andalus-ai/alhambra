# Commerce POS secure key injection M12

## Outcome

M12 introduces an asynchronous, host-overridable encryption-key provider for the
POS offline-order outbox's LocalDB initialization.

- `POSOrderSaveOutboxEncryptionKeyProvider` is the single key-resolution
  contract consumed by the LocalDB snapshot store.
- LocalDB initialization now waits for key resolution and rejects an empty key
  before opening storage.
- `posOrderSaveOutboxEncryptionKeyProvider` is the Riverpod host override
  point. A production host can adapt Alhambra's `SecureStore` contract and
  `FlutterSecureStoreAdapter` without coupling the POS module to a specific
  platform storage package.
- The old password remains available through an explicitly deprecated
  compatibility provider so existing LocalDB installations are not silently
  switched to a different key.

## Important security status

This milestone is an injection boundary, **not completion of secure key
rotation**. The default provider still resolves the historical
`kaysir-pos-outbox-local` password to preserve compatibility. That value is
known to the application and is not an acceptable long-term production secret.

The current repository call site exposes
`LocalDBService.initialize(encryptionPassword: ...)`, but the actual
LocalDB implementation is supplied by an external `kaysir` dependency and is
not present in this repository. Its database format, key derivation, existing
installation detection, re-key operation, atomicity, backup behavior and
failure recovery have not been verified. M12 therefore does not invent a
rotation API or generate a new key that could make existing sales data
unreadable.

## Host integration

A production host should override
`posOrderSaveOutboxEncryptionKeyProvider` with an implementation backed by
its platform secure-storage adapter. The resolver must return the exact
existing key for an existing database until a supported migration has been
completed. Do not replace the legacy key with a random key merely because the
secure store is empty: an existing encrypted database may still be present.

The existing Alhambra secure-storage pieces are:

- `alhambra_data`: platform-neutral `SecureStore` contract.
- `alhambra_data_secure`: `FlutterSecureStoreAdapter` backed by
  `flutter_secure_storage`.

The POS module intentionally depends on the narrow key-provider contract
rather than directly depending on Flutter secure storage. The host owns
platform selection, initialization, backup policy and secret lifecycle.

## Required follow-up before production rotation

1. Inspect and pin the actual `kaysir` LocalDB dependency version and source.
2. Verify whether encryption is database-wide or preference-scoped and whether
   other application features share the same LocalDB singleton.
3. Identify a supported re-key/re-encryption operation, including its
   interruption and rollback semantics.
4. Detect legacy installations without treating a missing secure-store entry
   as a new installation.
5. Back up and verify the existing database before migration.
6. Persist the new key in platform secure storage, re-encrypt atomically, reopen
   and verify the database, then retire the old key only after successful
   verification.
7. Test process termination at every migration boundary and prove queued POS
   orders survive restart and recovery.

## Validation status

- Source review confirms the key is now supplied through an injected
  asynchronous provider and empty values fail closed.
- The compatibility default intentionally retains the historical password.
- No database re-key was attempted because the external LocalDB migration
  contract is unavailable in this repository.
- Dart format, analyzer and automated tests were not run in this GitHub editing
  session. Host override, legacy database reopen and crash-recovery tests remain
  required before enabling key rotation.
