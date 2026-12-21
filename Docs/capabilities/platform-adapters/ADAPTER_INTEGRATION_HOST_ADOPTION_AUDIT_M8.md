# Adapter Integration and Host Adoption Audit M8

**Baseline:** `main` at `c714e26310ebd0034103c824e9d6da72620e195f`  
**Date:** 2026-12-21  
**Status:** repository source and documentation audit; not a runtime test or production-readiness certification.

## Purpose

M7 established the ownership and compatibility model. M8 checks whether the reusable adapter packages are documented, exercised by CI, and actually composed by a host/example. The key distinction is between:

- a package implementing a contract;
- a package being tested in isolation;
- a native plugin being exercised on a named OS runner;
- a real application host selecting and managing the adapter.

These are separate milestones of adoption. This audit does not treat one as proof of another.

## Executive findings

1. **The neutral data contract has a clear adapter boundary.** `alhambra_data` owns storage, database, file, connectivity, offline queue and sync contracts; it explicitly does not select a database or own capability schemas.
2. **Adapter package documentation is uneven.** Secure storage and sqflite have package READMEs with host responsibilities and evidence limits. The audited paths for SharedPreferences, local files, NetworkClient/Dio and connectivity have no package README at this baseline. A missing README is a documentation gap, not evidence that the package or implementation is absent.
3. **The starter host demonstrates one concrete adapter selection.** `examples/plugin_host_starter` depends on `alhambra_data_prefs` and its host lifecycle code exercises navigation preference persistence. The inspected starter manifest does not depend on sqflite, secure storage, local files, Dio or connectivity adapters.
4. **Native test coverage is uneven and must be read from exact run results.** The repository defines Android/iOS sqflite native lanes and Android/iOS secure-storage lanes; the native integration strategy records SharedPreferences Android verification, local-files Android CI pending, secure-storage Android/iOS CI pending, and connectivity device integration unverified.
5. **Package-level workflows are not host-adoption tests.** A package test or native plugin harness does not demonstrate that a separate product host configures, injects, scopes, and disposes the adapter correctly.
6. **Network adapter composition is not established by the inspected host example.** The NetworkClient contract and Dio adapter expose a reusable pairing, but the starter host does not select it; connectivity remains a separate optional adapter and is not proof of request reachability.

## Package-to-host adoption matrix

| Adapter/package | Contract and implementation evidence | Package docs at audited path | CI/native evidence in repository | Host adoption evidence in inspected starter |
|---|---|---|---|---|
| `alhambra_data` | Canonical neutral ports for KeyValueStore, SecureStore, Database, FileStore, ConnectivityMonitor and sync/offline contracts | Present; clearly states ownership and limits | Package test instructions; not native evidence | Imported directly by starter as a contract dependency |
| `alhambra_data_prefs` | SharedPreferences implementation of KeyValueStore | README absent at audited path | Dedicated workflow runs Flutter package tests on VM and Chrome; separate native integration strategy records Android API 35 verification | Present in starter `pubspec.yaml`; navigation preference lifecycle/store is the example host consumer |
| `alhambra_data_secure` | flutter_secure_storage implementation of SecureStore | Present; host owns configuration, credential lifecycle and recovery | Dedicated workflow defines package, Android Keystore and iOS Keychain jobs; strategy says native lanes were added and awaiting CI evidence at audit baseline | Not a dependency in inspected starter |
| `alhambra_data_file_local` | path_provider + dart:io FileStore implementation | README absent at audited path | Native integration strategy says Android emulator lane added/pending; package filesystem tests do not exercise native path-provider channel | Not a dependency in inspected starter |
| `alhambra_data_sqflite` | Native sqflite implementation of shared Database contract | Present; host owns path/schema/migration/tenant/encryption/backup | Dedicated workflow defines FFI contract tests and Android/iOS simulator native lanes; M18 record documents tested scenario and explicit limits | Not a dependency in inspected starter |
| `alhambra_data_sqlite` | Pure-Dart sqlite3 implementation | Present | Package/FFI evidence only; not mobile plugin registration | Not a dependency in inspected starter |
| `alhambra_data_sembast` | Pure-Dart Sembast storage adapters | No README was inspected as part of this focused host audit | Package-specific workflow/evidence was not evaluated here | Not a dependency in inspected starter |
| `alhambra_network` | Neutral NetworkClient, request/response, auth provider, interceptor and retry contracts | README absent at audited path | Workflow/test evidence not evaluated in this audit | Not a dependency in inspected starter |
| `alhambra_network_dio` | Dio implementation of NetworkClient and SSE client | README absent at audited path | Manifest shows pure-Dart dependency; dedicated CI evidence not established by this audit | Not a dependency in inspected starter |
| `alhambra_network_connectivity` | connectivity_plus implementation of ConnectivityMonitor | README absent at audited path | Native/device integration explicitly unverified in the strategy | Not a dependency in inspected starter |

**Interpretation:** “Not a dependency in inspected starter” is deliberately narrow. It does not claim no other consumer exists in the repository. This is a bounded audit of the canonical starter host and the listed package surfaces, not a complete whole-repository consumer graph.

## Verified host composition slice

The inspected `examples/plugin_host_starter/pubspec.yaml` directly depends on:

- `alhambra_data`
- `alhambra_data_prefs`
- `alhambra_plugin_api`
- `alhambra_plugin_runtime`
- `alhambra_plugin_host`
- `alhambra_ui`

The starter also contains `plugin_navigation_preference_store.dart` and `plugin_navigation_preference_lifecycle.dart`. Together with the declared SharedPreferences adapter dependency, these files provide a concrete host-adoption example for persisted navigation preferences.

The starter is not a universal storage/network bootstrap example. It should not acquire every adapter just to demonstrate them; separate focused examples or host fixtures are preferable where lifecycle semantics differ.

## Host-adoption responsibilities

For each adapter a real host chooses, its composition root should explicitly own:

- **Selection:** optional dependency and environment/platform eligibility; no implicit global default.
- **Construction:** plugin options, path, database schema callbacks, transport configuration and injected collaborators.
- **Scope:** tenant/user/workspace partitioning where relevant; authorization and domain schema remain outside generic adapters.
- **Lifecycle:** initialization order, readiness, cancellation, stream subscription, close/dispose and app shutdown.
- **Failure policy:** surface initialization and I/O failures; never silently downgrade durable storage to memory/preferences.
- **Recovery:** migrations, backup/restore, key loss, corrupt data, reinstall and process death where required by the product.
- **Observability:** safe diagnostics with no tokens, secret values, raw sensitive payloads or private paths.
- **Verification:** host-level tests against the selected adapter and the actual target platform, separate from package contract tests.

Connectivity is advisory: a “connected” signal is not proof that a backend is reachable or that a request is safe to retry. HTTP retries, idempotency, authentication and timeout policy belong to the NetworkClient/host configuration and operation semantics.

## Priority remediation

### P0 — Close documentation gaps

- Add concise READMEs for `alhambra_data_prefs`, `alhambra_data_file_local`, `alhambra_network`, `alhambra_network_dio` and `alhambra_network_connectivity`.
- Each README should state its contract, public entrypoint, host construction/lifecycle, supported and unverified platforms, test commands and explicit non-guarantees.
- Link the adapter docs from the neutral contract and platform-adapters index without duplicating the full compatibility matrix.

### P1 — Make host composition reproducible

- Keep the starter host focused on the SharedPreferences navigation preference example.
- Add a focused optional storage host fixture only if it demonstrates a distinct lifecycle or migration behavior that package tests cannot.
- Add a focused NetworkClient host example showing host-owned base URI, auth provider, timeout/retry policy, injection and disposal. Avoid hard-coded real credentials or live network requirements in tests.
- Add connectivity composition only where a consumer actually needs it; keep network availability distinct from request success.

### P2 — Complete native evidence

- Record exact current workflow run IDs and conclusions for sqflite Android and iOS separately.
- Record exact current workflow run IDs and conclusions for secure-storage Android and iOS separately.
- Complete local-files Android evidence and decide whether iOS coverage is required by its actual consumer contract.
- Keep connectivity native verification explicitly unverified until a device-backed plugin test exists and passes.
- Do not promote any status from pending to verified based solely on workflow YAML or a queued run.

### P3 — Validate real consumers before expanding abstractions

- Inventory actual imports/dependencies in consuming applications and capability packages before adding a shared bootstrap helper.
- Prefer host-owned composition functions or small adapter factories only when multiple consumers share the same real lifecycle contract.
- Do not create a second service locator, storage registry, network stack or adapter manager.
- Keep capability-specific schema, tenant policy, credential policy and UI out of generic infrastructure adapters.

## Non-goals and limitations

- No package source, dependency, manifest, SDK constraint, workflow or runtime behavior is changed by M8.
- No whole-repository consumer graph, runtime launch, Dart/Flutter test, native simulator or physical-device test was performed for this audit.
- Workflow definitions are not run results. Historical strategy statements are reproduced with their stated pending/unverified limitations.
- Absence of a README or absence from the starter manifest is not proof that an implementation or consumer does not exist elsewhere.
- No production durability, encryption, backup/restore or network reliability certification is made.

## Exit criteria for a future implementation milestone

A follow-up implementation should be selected only after the missing consumer requirement is clear. For each chosen adapter, require:

1. A documented neutral contract and public API.
2. A host-owned construction/configuration example.
3. Package unit/contract tests.
4. Native plugin integration for each claimed OS, when applicable.
5. Host adoption tests covering lifecycle and failure behavior.
6. Exact CI run links and toolchain versions.
7. Explicit migration, recovery and production rollout ownership.
