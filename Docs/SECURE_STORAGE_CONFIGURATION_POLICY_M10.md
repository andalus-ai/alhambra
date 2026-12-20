# Secure Storage Configuration Policy — M10

**Status:** Configuration policy defined; native process-restart verification is tracked separately by the M9 Android/iOS workflow. This document describes a recommended host configuration for the currently pinned `flutter_secure_storage 9.2.4` integration. It is not a claim that backup/restore, locked-device, reinstall, or hardware-backed behavior has been tested.

## Scope and ownership

`alhambra_data_secure` is an adapter over the existing `alhambra_data.SecureStore` contract. It must remain an optional platform adapter, not a second credential-management system.

The host application owns:
- platform options and the security/usability trade-off for its product;
- Android manifest and backup/data-extraction rules;
- iOS entitlements, app identity, Keychain access groups and lifecycle policy;
- plugin upgrade and data-migration rollout;
- recovery, re-authentication and incident response behavior.

The adapter must not silently impose app-wide manifest changes, biometric prompts, Keychain groups, or destructive recovery behavior.

## Recommended baseline for authentication credentials

For applications storing Numou access/refresh credentials, use a host-created `FlutterSecureStorage` instance and inject it into `FlutterSecureStoreAdapter`. The following configuration is a conservative baseline for the pinned 9.2.4 API:

```dart
const secureStorage = FlutterSecureStorage(
  aOptions: AndroidOptions(
    encryptedSharedPreferences: true,
    resetOnError: false,
  ),
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.unlocked_this_device,
    synchronizable: false,
  ),
);
final secureStore = FlutterSecureStoreAdapter(secureStorage);
```

Why these choices:
- Android uses the plugin's encrypted shared-preferences mode supported by 9.2.4. Keep `resetOnError: false`: a cryptographic/read failure must not silently erase credentials and disguise data loss as a clean sign-out.
- iOS uses `unlocked_this_device`, which restricts access to while-unlocked and prevents Keychain item migration to another device. `synchronizable: false` avoids iCloud Keychain synchronization.
- The stricter iOS accessibility choice means background work cannot read the item while the device is locked. If a product genuinely requires post-first-unlock background access, it may choose `first_unlock_this_device` after a documented threat/usability review. Do not use the cross-device-migrating `first_unlock` by default for authentication credentials.

These settings are not a universal policy for every secret. A product with a different lifecycle (for example, a background-only service credential) must explicitly document its access needs and risk decision.

## Android host release requirements

The library cannot configure a consuming application's backup policy. Before release:

1. Inspect the merged release manifest, not only the source manifest.
2. Review both legacy Auto Backup and Android 12+ data-extraction rules for the app's target SDK.
3. Exclude the secure-storage plugin's encrypted preference data from cloud backup and device-to-device transfer unless a separately designed, tested migration explicitly supports it. Restoring ciphertext without its Keystore key can make it unreadable.
4. Do not disable all application backup indiscriminately if the product needs backup for unrelated user data; use narrow, verified exclusions where possible.
5. Test upgrade from the previous released configuration with disposable data. Never test migration by risking real user credentials.

The exact preference-file names and backup-rule syntax are upstream-plugin/version details. Verify them against the resolved plugin and generated release artifact whenever the dependency changes; do not copy stale exclusions from another app.

## iOS host release requirements

- Keep `synchronizable: false` for tenant-bound authentication credentials.
- Choose Keychain accessibility intentionally. `unlocked_this_device` is the recommended baseline; `first_unlock_this_device` is an explicit background-access trade-off.
- Do not add a shared Keychain access group unless multiple signed app targets genuinely need the same credential store and the security boundary is reviewed.
- Treat bundle identifier, signing team, entitlements and access-group changes as storage migrations. Validate upgrade behavior on a physical-device release build before shipping.
- Do not claim Secure Enclave or biometric protection: the pinned 9.2.4 `IOSOptions` API does not expose the later `useSecureEnclave` option. A future plugin upgrade and separate device-backed tests would be required.

## Failure and recovery policy

- A read/decryption error is not equivalent to “no session”. Surface a typed storage failure to the auth/session layer; fail closed and require an explicit recovery or re-authentication path.
- Never automatically call `deleteAll` or clear the tenant envelope in response to an unknown plugin exception.
- Keep `resetOnError` disabled unless a product explicitly accepts destructive reset semantics and tests the user-visible recovery flow.
- Log only error category, platform, plugin version and correlation metadata. Never log token values, serialized envelopes, Keychain contents, cryptographic material or raw platform exception text that may contain sensitive data.
- Sign-out and tenant-switch cleanup must continue to use the existing Numou lifecycle orchestration. Do not add a parallel token cache or independent logout path.

## Upgrade and migration gates

Every `flutter_secure_storage` upgrade must include:
1. A reviewed changelog/API diff for Android and Apple options, cipher defaults, minimum OS/SDK and migration behavior.
2. An explicit dependency lockfile update and host configuration review.
3. Android/iOS native read-after-write, process-restart and cleanup tests using disposable data.
4. Upgrade-path tests from the previously shipped plugin/configuration; a green fresh-install test is insufficient.
5. A documented rollback/re-authentication strategy for unreadable legacy records.
6. A security review before changing cipher algorithms, preference namespace, Keychain accessibility, synchronizability, access group or app identity.

Do not enable an upstream automatic cipher migration or backup-based migration solely because a new version offers it. First establish the exact old/new format behavior and test interruption, recovery and rollback on each supported platform.

## Evidence matrix

| Claim | Required evidence | Current status |
|---|---|---|
| Adapter maps SecureStore calls | Package tests | Existing package tests |
| Data survives process restart while unlocked | Native Android and iOS harness | M9 workflow pending at policy authoring |
| Data unavailable while device locked | Locked-device test on target OS | Not tested |
| Data excluded from cloud/device backup | Inspect merged backup rules and restore test | Not tested |
| Data does not migrate to another iOS device | Device migration/restore test and accessibility config | Not tested |
| Plugin upgrade preserves existing records | Upgrade test from prior shipped version | Not tested |
| Secure Enclave/hardware-backed key custody | Explicit supported API and hardware/device evidence | Not established |

A status may be promoted only with a linked workflow/device result and exact toolchain, plugin and platform versions. “Configured” is not “verified”.

## Version-specific references

- `flutter_secure_storage 9.2.4` Android options: https://pub.dev/documentation/flutter_secure_storage/9.2.4/flutter_secure_storage/AndroidOptions-class.html
- `flutter_secure_storage 9.2.4` iOS options: https://pub.dev/documentation/flutter_secure_storage/9.2.4/flutter_secure_storage/IOSOptions-class.html
- `flutter_secure_storage 9.2.4` Keychain accessibility: https://pub.dev/documentation/flutter_secure_storage/9.2.4/flutter_secure_storage/KeychainAccessibility.html
- Upstream 9.2.4 changelog: https://pub.dev/packages/flutter_secure_storage/changelog

Revalidate these references and recommendations against the exact resolved version before changing the dependency.
