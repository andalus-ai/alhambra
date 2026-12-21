# alhambra_data_secure

Optional Flutter adapter implementing the shared `alhambra_data.SecureStore`
contract through `flutter_secure_storage`.

## Ownership

- Owns the translation between SecureStore operations and the upstream secure
  storage plugin.
- Does not own token/session lifecycle, credential schema, tenant switching,
  backup policy, Keychain groups/entitlements, Android manifest rules,
  re-authentication policy or application-wide secret management.
- The host constructs/configures the upstream storage instance and injects it
  into the adapter. Do not create a second credential store or silently clear
  credentials after read/decryption errors.

## Platform configuration

The manifest depends on Flutter and `flutter_secure_storage`; this is a
platform adapter, not part of the pure-Dart `alhambra_data` contract package.
The package's manifest lower bounds are not evidence that every platform or
current plugin version has been verified.

See [Secure Storage Configuration Policy M10](../../Docs/SECURE_STORAGE_CONFIGURATION_POLICY_M10.md)
for the pinned plugin configuration, Android backup exclusions, iOS Keychain
accessibility, failure behavior and upgrade gates. See
[Secure Envelope Recovery M11](../../Docs/SECURE_STORAGE_RECOVERY_M11.md)
for fail-closed format handling. Both documents distinguish configuration and
deterministic parser tests from native device evidence.

## Verification

Package test entrypoint: `test/flutter_secure_store_test.dart`.

Run `flutter analyze` and `flutter test` from this directory. These package
tests do not establish process-restart, locked-device, backup/restore,
reinstall, migration or hardware-backed key behavior. Require Android and iOS
device/emulator evidence for those claims.
