# Platform Adapter Ownership and Compatibility Matrix M7

**Status:** source-backed documentation baseline, 2026-12-21  
**Scope:** package ownership, SDK boundaries, platform claims and verification evidence. This is not a new platform-support certification.

## Purpose

Alhambra is a neutral framework foundation. Platform integrations are optional implementations of neutral contracts; they must not become mandatory dependencies of the contracts or of unrelated capabilities.

This document complements, rather than replaces, the executable SDK matrices and native integration records:

- [Flutter SDK compatibility](../../FLUTTER_UI_SDK_COMPATIBILITY.md)
- [Native plugin integration strategy](../../FLUTTER_PLUGIN_INTEGRATION_TEST_STRATEGY.md)
- [Minimum Dart SDK compatibility](../../MINIMUM_DART_SDK_COMPATIBILITY.md)
- [Package API compatibility governance](../../PACKAGE_API_COMPATIBILITY_GOVERNANCE.md)
- [Hardware and device integration](../hardware/README.md)

## Ownership model

| Layer | Canonical owner | Responsibility | Must not own |
|---|---|---|---|
| Neutral contracts | `alhambra_data`, `alhambra_network`, `alhambra_core` | Ports, values, transport abstractions and shared semantics | Flutter plugins, OS lifecycle, concrete database selection |
| Pure-Dart implementation | `alhambra_data_sqlite`, `alhambra_data_sembast`, `alhambra_network_dio` | Optional engine/transport implementations | Flutter host setup or product-specific schemas |
| Flutter/platform adapter | `alhambra_data_file_local`, `alhambra_data_prefs`, `alhambra_data_secure`, `alhambra_data_sqflite`, `alhambra_network_connectivity` | Bridge a neutral contract to an upstream Flutter/native plugin | Domain policy, host credentials, tenant authorization, backup/recovery policy |
| Capability adapter | e.g. identity SQLite, POS persistence, hardware scanner | Capability-specific persistence or device integration | General-purpose replacement for neutral infrastructure |
| Application host | consuming app / host composition root | Select optional adapters, configure paths/options, own lifecycle and recovery | Re-implementing shared adapter contracts per feature |

Dependency direction is inward: a platform adapter may depend on its neutral contract; the contract must never import the adapter. A capability may depend on a neutral contract and receive a selected implementation from its host. Avoid creating a second storage, connectivity, network or plugin lifecycle abstraction when an existing canonical port already covers the need.

## Package inventory

Manifest constraints describe declared compatibility only. The verification column refers to the existing workflow or documentation record, not a fresh run performed by this documentation change.

| Package | Kind and canonical role | Declared SDK boundary | Verification / limitation |
|---|---|---|---|
| `alhambra_data` | Pure-Dart storage and connectivity contracts | Dart `>=3.0.0 <4.0.0` | Covered by minimum-Dart matrix; no concrete platform behavior |
| `alhambra_data_sqlite` | Pure-Dart `sqlite3` implementation | Dart `>=3.0.0 <4.0.0` | VM/desktop-oriented; not a Flutter mobile plugin |
| `alhambra_data_sembast` | Pure-Dart Sembast implementation | Dart `>=3.0.0 <4.0.0` | Package-level Dart tests do not establish native durability |
| `alhambra_data_file_local` | Flutter path-provider / filesystem adapter | Dart `>=3.0.0`, Flutter `>=3.0.0` | Android native harness documented as pending in integration strategy; do not infer iOS/Web support |
| `alhambra_data_prefs` | Flutter SharedPreferences adapter | Dart `>=3.0.0`, Flutter `>=3.0.0` | Android API 35 emulator evidence is recorded for an earlier run; no blanket durability/process-death claim |
| `alhambra_data_secure` | Flutter secure-storage adapter | Dart `>=3.0.0`, Flutter `>=3.0.0` | Android Keystore and iOS Keychain harnesses recorded as added/pending; require current CI evidence before asserting native verification |
| `alhambra_data_sqflite` | Flutter SQLite adapter over shared Database contract | Dart `>=3.7.0`, Flutter `>=3.29.0` | Android/iOS native integration workflow and prior native integration record exist; simulator evidence is not a production durability guarantee |
| `alhambra_network` | Pure-Dart transport contracts | Dart `>=3.0.0 <4.0.0` | Minimum-Dart matrix; no platform channel ownership |
| `alhambra_network_dio` | Dio implementation of NetworkClient | Dart `>=3.0.0 <4.0.0` | Pure-Dart transport adapter; validate package tests and consumer behavior separately |
| `alhambra_network_connectivity` | Flutter connectivity_plus bridge to ConnectivityMonitor | Dart `>=3.0.0`, Flutter `>=3.0.0` | Native/device-backed integration is explicitly not established |
| `alhambra_adapter_batik` | Flutter UI bridge between Alhambra UI and Batik | Dart `>=3.0.0`, Flutter `>=3.10.0` | Depends on an external local Batik path; this manifest alone does not establish portable CI/release readiness |
| `alhambra_data_secure` / `alhambra_data_sqflite` | Native plugin-backed storage | See rows above | Native plugin integration is distinct from unit/FFI tests |

The table is intentionally scoped to representative platform/transport packages. It is not a complete manifest inventory or a declaration that every listed package is publishable.

## Evidence levels and claim rules

Use these labels consistently in package READMEs, capability docs and release notes:

1. **Declared** — manifest constraints and dependencies exist.
2. **Resolved** — dependency resolution completed for an exact SDK/toolchain.
3. **Analyzed** — static analysis completed for that exact SDK/toolchain.
4. **Unit/contract tested** — package tests passed; fakes and FFI are identified.
5. **Native integration tested** — actual upstream plugin registration/platform channel exercised on a named OS runner/emulator/simulator.
6. **Host adoption tested** — a consuming host composes, initializes, uses and disposes the adapter.
7. **Production validated** — operational, migration, backup/restore, failure and target-device evidence exists for the actual deployment profile.

A higher level does not follow from a lower one. In particular:

- A Flutter package compiling does not prove Android, iOS, macOS, Windows or Web support.
- An upstream plugin's platform list does not prove Alhambra's adapter is validated there.
- Desktop FFI tests do not prove mobile plugin registration or OS storage semantics.
- An emulator/simulator test does not prove every OEM device, locked-device behavior, reinstall, backup/restore, power-loss durability or production recovery.
- A declared minimum SDK is not an executable compatibility result.
- A CI workflow existing is not evidence that its latest run passed. Link exact run IDs and record exact SDK/plugin versions when making a verified claim.

## Platform selection guidance

| Need | Prefer | Host responsibility |
|---|---|---|
| Pure-Dart persistence for VM/server/desktop where supported | `alhambra_data_sqlite` or `alhambra_data_sembast` | File location, lifecycle, migration, backup, encryption and recovery |
| Flutter app preferences | `alhambra_data_prefs` | Non-secret preference policy and host lifecycle |
| Flutter secrets/credentials | `alhambra_data_secure` | Keychain/Keystore configuration, entitlements, backup exclusions, credential lifecycle and recovery |
| Flutter local files | `alhambra_data_file_local` | Safe directory selection, permissions, retention and backup policy |
| Android/iOS native SQLite | `alhambra_data_sqflite` | Schema, path, migration, tenant partitioning, encryption and backup |
| Connectivity state | `alhambra_network_connectivity` | Treat connectivity as a hint, not proof that a request will succeed; handle stream lifecycle |
| HTTP transport | `alhambra_network` + optional `alhambra_network_dio` | Configure endpoints, auth providers, timeouts, retry/idempotency and telemetry |
| Hardware/device features | Host-injected hardware ports and optional device adapters | Permissions, lifecycle, device capability checks, teardown and fallback UX |

Do not silently replace a failed durable store with preferences or in-memory state. A fallback changes durability and recovery semantics and must be an explicit host/product decision.

## Required adapter contract

Every reusable adapter should document, proportionately:

- The neutral contract it implements and its public entrypoint.
- The exact upstream plugin/engine and relevant version constraints.
- Supported and unverified OS targets, separately.
- Host-supplied configuration, lifecycle and resource ownership.
- Error translation, cancellation, concurrency and disposal behavior.
- Persistence, migration, encryption, backup and recovery limits where applicable.
- Unit/contract, native integration and host-adoption evidence with exact toolchain.
- Optional dependency status and how a host selects the adapter without importing it into neutral packages.

Do not add a capability-specific wrapper merely to rename a neutral adapter. Add a domain-near composite only when it contributes real policy or workflow; keep the underlying atomic contract/adapter reusable.

## CI maintenance rules

- Keep workflow path filters aligned with every package included in a matrix.
- Keep pure-Dart and Flutter matrices separate.
- Pin explicit regression SDKs and retain a moving stable lane where appropriate; log exact resolved versions.
- Run native plugin jobs only on compatible OS runners and label the target platform in the job.
- A skipped workflow due to path filters is not a pass for an untested package.
- Do not broaden a support claim based on a workflow that tests only another package.
- Before changing SDK lower bounds, inspect dependency constraints and run the affected package's actual resolution, analysis and tests.
- Keep native/device test evidence separate from FFI and mocked tests.

## Gaps and next gates

1. Establish current run links and status for the Android/iOS sqflite native workflow and the secure-storage native harnesses.
2. Complete the local-files Android emulator lane and decide whether iOS coverage is required by its intended consumer contract.
3. Add a real native connectivity integration test only if the adapter's production contract requires OS plugin behavior beyond injected stream/contract tests.
4. Resolve the external Batik path dependency into a reproducible repository/CI dependency before claiming independent adapter portability.
5. Expand the Flutter matrix only after package ownership, platform declarations and tests are reviewed; do not add every Flutter package mechanically.
6. Add host-adoption coverage for adapters that have lifecycle/configuration requirements not exercised by their package tests.

No source code, package manifest, runtime behavior, SDK constraint or platform support claim is changed by M7.
