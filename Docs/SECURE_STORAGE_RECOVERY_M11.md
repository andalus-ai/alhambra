# Secure Envelope Recovery and Format Compatibility — M11

**Status:** Parser hardening and deterministic recovery tests added. CI evidence is pending.

## Scope

The Numou secure tenant store currently writes a single versioned envelope (`version: 1`) through the existing `SecureStore` contract. M11 strengthens the failure boundary for records that are malformed, incomplete or written by a future/unsupported format.

This milestone does not introduce an automatic migration, a second credential store, or a destructive recovery path.

## Required behavior

- A valid supported envelope is decoded into tenant metadata and credentials.
- Invalid JSON, an unsupported envelope version, missing or mistyped token fields, invalid expiry, and invalid tenant metadata fail closed.
- Invalid records remain untouched. The store must not silently delete, reset, overwrite or reinterpret a record after a decode failure.
- Invalid tenant metadata is reported consistently as a `FormatException`, rather than leaking constructor-level `ArgumentError` from deserialization.
- The host/session layer decides whether to request re-authentication, present a recovery state, or initiate an explicitly approved migration.
- Never log the raw envelope or token values as part of a recovery diagnostic.

## Compatibility and migration rules

The envelope version is a storage-format version, not the Numou API contract version.

For a future format change:
1. Add explicit version-specific decoders and fixtures for every supported legacy version.
2. Define the new write format and migration transaction semantics before enabling migration.
3. Preserve the old record until the new record has been completely written and verified.
4. Define interruption behavior for failure before, during and after migration.
5. Keep migration idempotent and prevent an older app version from overwriting a newer format.
6. Test upgrade from a real prior released format on Android and iOS using disposable credentials.
7. Do not delete an unsupported future-version record; an older client must fail closed and leave it available for a newer client or an explicit recovery path.

No legacy envelope migration is needed for M11 because the current adapter has only one established format version in this repository. Do not create speculative v0 fixtures or infer formats from undocumented historic data.

## Test coverage added

`packages/alhambra_numou/test/numou_secure_tenant_context_store_test.dart` now verifies:
- malformed JSON fails closed;
- unsupported version fails closed and preserves the exact stored record;
- missing token fields fail closed and preserve the exact stored record;
- malformed expiry fails closed and preserves the exact stored record; and
- empty tenant identity fails closed as a format error and preserves the exact stored record.

These are deterministic package tests using the existing in-memory SecureStore contract. They do not establish native Keychain/Keystore migration, device-lock, backup/restore or reinstall behavior.

## Release gates still open

- M9 Android and iOS process-restart jobs must pass before claiming native process-restart persistence.
- Backup and restore behavior requires explicit Android backup-rule inspection and restore tests, plus a separately scoped iOS migration/restore test.
- Locked-device accessibility requires dedicated device-state tests for each selected Keychain accessibility policy.
- Plugin upgrades require old-version-to-new-version upgrade tests. A fresh install is not sufficient.
- A future envelope migration requires interrupted-write and rollback tests on both platforms.

See `Docs/SECURE_STORAGE_CONFIGURATION_POLICY_M10.md` for host configuration, platform ownership and upstream plugin upgrade gates.
