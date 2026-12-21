# Foundation, UI and plugin package ownership M5

**Baseline:** main at 87653f84359e85185be25261742e039dea6436ca  
**Scope:** source-backed package ownership and dependency map for Foundation,
UI and Plugin Runtime.  
**Evidence boundary:** package manifests, public barrels, selected tests and
package-local guidance were inspected. This document does not claim tests were
run, all downstream consumers were exhaustively audited, or any platform is
production-verified.

## 1. Package ownership map

| Package | Role and owns | Runtime dependency direction | Public entrypoint |
|---|---|---|---|
| [alhambra_core](../../packages/alhambra_core/README.md) | Shared Dart primitives and contracts: IDs, results/errors, resource metadata, lifecycle, pagination, filters/sort, commands/queries, events and versioning. | meta; no Flutter dependency in its manifest. | package:alhambra_core/alhambra_core.dart |
| [alhambra_ui](../../packages/alhambra_ui/README.md) | Shared Flutter presentation: tokens, layouts, shells, components and presentation contracts. | Flutter + alhambra_core. | package:alhambra_ui/alhambra_ui.dart |
| [alhambra_plugin_api](../../packages/alhambra_plugin_api/README.md) | Plugin metadata, plugin/context contracts, contribution models, composition/lifecycle ports, capability, packaging, discovery and UI contribution contracts. | Flutter SDK + alhambra_core. | package:alhambra_plugin_api/alhambra_plugin_api.dart |
| [alhambra_plugin_runtime](../../packages/alhambra_plugin_runtime/README.md) | Host-side implementations: plugin manager, registries, capability negotiation, composition, lifecycle, discovery, packaging, recovery and revocation. | Flutter SDK + alhambra_plugin_api + crypto. | Full: alhambra_plugin_runtime.dart; narrow activation: alhambra_plugin_runtime_core.dart. |
| [alhambra_plugin_host](../../packages/alhambra_plugin_host/README.md) | Application host lifecycle orchestration, resource disposal and read-only host health projections. | Flutter SDK + alhambra_plugin_api + alhambra_plugin_runtime + alhambra_data. | package:alhambra_plugin_host/alhambra_plugin_host.dart |

The inspected direct dependency direction is:

    alhambra_ui ------------------------> alhambra_core

    alhambra_plugin_host ---------------> alhambra_plugin_runtime
             |                                      |
             +--------------------------> alhambra_plugin_api
                                                    |
                                                    v
                                              alhambra_core

    alhambra_plugin_host ---------------> alhambra_data

Capabilities and application hosts adapt their domain state to alhambra_ui
presentation and compose plugin API/runtime/host lifecycle only when required.
The diagram represents direct package dependencies inspected in manifests,
not every transitive dependency or every application composition.

## 2. Contracts versus implementations

- **Core** is a dependency-light primitive layer. It must not absorb UI,
  persistence, plugin lifecycle or vertical business rules.
- **Plugin API** is the public contract boundary. Runtime implementations and
  host adapters depend on these contracts; the API must not absorb runtime
  registries, concrete storage, host orchestration or UI widgets.
- **Plugin Runtime** implements plugin activation and contribution composition.
  It is not the application host and does not make UI visibility equivalent to
  authorization.
- **Plugin Host** coordinates lifecycle and application-owned resources. The
  host still owns infrastructure creation, authenticated identity, trusted
  service injection, request draining, process signals, readiness endpoints,
  authorization and deployment composition.
- **UI** remains a separate presentation foundation. Plugin navigation and
  shell contributions are adapted at the host boundary; UI must not grow a
  second plugin API or runtime.

Do not create duplicate managers, registries, lifecycle coordinators, service
graphs, shell/plugin contribution APIs or persistence abstractions. Extend the
canonical owner or add a narrowly scoped adapter only when a real contract gap
is demonstrated.

## 3. Important SDK coupling to resolve deliberately

The current manifests show:

- alhambra_core has no Flutter dependency.
- alhambra_ui, alhambra_plugin_api, alhambra_plugin_runtime and
  alhambra_plugin_host declare Flutter SDK dependencies.
- alhambra_plugin_api README describes its contracts as framework-neutral,
  but its current manifest depends on Flutter and its public barrel re-exports
  alhambra_core.

Therefore, "framework-neutral" currently describes the intended semantic
contract boundary, not a pure-Dart package dependency guarantee. Do not claim
the API package can be consumed by a non-Flutter Dart runtime until the Flutter
dependency and all exported contract imports are audited and removed or
isolated behind a compatible package boundary. Any future split must preserve
the existing public barrel as a compatibility facade and be justified by real
non-Flutter consumers.

## 4. UI composition contract

Use the shared three-layer placement model:

- **Atomic UI** owns neutral visual behavior and semantics.
- **Composite UI** combines atomics into a reusable domain-neutral pattern;
  place it in alhambra_ui only when multiple independent capabilities need
  the same stable contract.
- **Domain-specific UI** maps capability state, terminology and policy into
  presentation and remains in the owning capability.

All shared components accept presentation data and caller-owned callbacks.
Fetching, authorization, persistence, routing and domain mutations remain
outside the shared UI package. Keep capability-owned compositions local when
they have only one domain consumer. The canonical model is
[UI Component Composition Model M0](../architecture/UI_COMPONENT_COMPOSITION_MODEL_M0.md).

## 5. Plugin host lifecycle contract

The inspected host package delegates activation ordering and rollback to
PluginStartupCoordinator, deactivation ordering to PluginShutdownCoordinator,
and disposes application-registered resources in reverse registration order.
It deliberately does not own discovery, infrastructure construction, process
signals, request draining, readiness endpoints, timeouts, backup scheduling
or automatic recovery.

The runtime's focused alhambra_plugin_runtime_core.dart entrypoint exports
ExtensionRuntime and PluginManager without importing every optional
installation, recovery and revocation subsystem. Prefer this narrow entrypoint
when a host only needs compiled plugin activation and contribution registration.

Plugin visibility, registration or command ownership is not authorization.
Protected operations must validate authenticated principal, tenant/workspace
scope and permissions at the host/backend boundary.

## 6. Verification inventory

The following test entrypoints exist in the inspected package trees:

| Package | Source-backed test surface (examples) | What this does not prove |
|---|---|---|
| alhambra_core | test/alhambra_core_test.dart covers core primitives and contracts. | Flutter integration, persistence, platform behavior or all consumers. |
| alhambra_ui | Widget tests include status components, Home/Admin shells, dashboard composition, search/form controls and navigation presentation. | Native plugin registration, real device/browser compatibility or application authorization. |
| alhambra_plugin_api | Contract tests include API surface, application profiles, lifecycle storage/health/maintenance and navigation contributions. | Runtime correctness or durable adapter guarantees. |
| alhambra_plugin_runtime | Tests cover plugin manager lifecycle, registries, dependency ordering, composition, persistence/recovery, package verification and revocation. | Production external persistence, cryptographic provider quality or all-host integration. |
| alhambra_plugin_host | Tests cover host lifecycle, resource disposal, health and dashboard preference stores. | Process-level shutdown, deployment readiness endpoints or all native storage platforms. |

Run package-local checks from each package. Record the actual Flutter/Dart
version, command, exit status and CI/device target when reporting results.
Unit/widget test presence is not a successful test run, and mocked storage is
not native adapter verification.

## 7. Compatibility and change rules

- Preserve established public barrels while internal implementations are
  consolidated.
- Treat deprecated exports as compatibility surfaces; new code uses canonical
  APIs, and retirement requires a consumer audit and migration window.
- Do not split packages solely to make the diagram look cleaner. A split needs
  independent ownership/versioning value, verified dependency direction,
  downstream consumer inventory, tests and a compatibility facade.
- Do not add vertical dependencies to alhambra_core or alhambra_ui.
- Do not add a second plugin manager, contribution registry, lifecycle
  coordinator, dashboard registry or shell composition engine.
- Keep optional installation, persistence and platform adapters separate from
  the minimal activation/runtime path.
- Update this map when a manifest, public barrel or ownership contract changes;
  include the source path and verification evidence in the same change.
