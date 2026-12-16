# Billing Host Adapter Contract — M2-D2

**Status:** Source-backed adapter contract and implementation gate. This milestone does not add a Billing plugin implementation or migrate legacy routes.

## Decision

Billing will be exposed through a separate optional host adapter implementing the existing `AlhambraPlugin` API. The adapter must use the host-owned `PluginManager`, `PluginContext.ui.views` and `PluginContext.ui.navigation` registrars. No Billing-specific plugin manager, route manager, registry or manifest format is permitted.

The exact-money package `ky_billing_domain` remains independent of Flutter, Riverpod, GoRouter, persistence and the plugin runtime.

## Verified host API behavior

Source inspection of `packages/alhambra_plugin_api` and `packages/alhambra_plugin_runtime` establishes:

- `AlhambraPlugin` requires metadata and asynchronous `activate(PluginContext)`; `deactivate` is asynchronous.
- `PluginContext.ui.views.register(ViewContribution)` and `ui.navigation.register(NavigationContribution)` are the supported UI contribution points.
- `ui.navigation.registerGroup(NavigationGroup)` assigns the current plugin as the group owner inside `RuntimePluginContext`. Do not call the lower-level runtime registry directly.
- The runtime assigns ownership to view/navigation contributions through its scoped registrars, validates contributions after activation, and removes owner contributions if activation fails.
- Deactivation removes owned workbench views, invokes the plugin's `deactivate`, then unregisters all remaining owner contributions even when plugin deactivation reports an error.
- Navigation group and item IDs are ownership-checked. Owner cleanup removes both.
- Navigation `contexts` are presentation visibility hints, not authorization.
- A `NavigationContribution.viewId` associates a navigation entry with a registered view; it is not a deep-link or router contract.

The repository's `examples/plugin_host_starter/lib/gantt_plugin.dart` is the verified composition example. Its integration test demonstrates registration and deactivation cleanup. Reuse the integration pattern, not Gantt's domain models or provider graph.

## Billing package boundary

The current `ky_billing` package is not a safe adapter dependency yet:

- Its root barrel still exports only the generated Calculator placeholder.
- Its source tree mixes invoice UI/application logic with legacy feature routes, GoRouter page construction, Riverpod providers and unrelated product/cart/checkout and business-domain workspaces.
- The manifest does not declare all directly imported runtime packages.
- Legacy `ky_core` and `kaysir` route abstractions have no verified local package manifests in the repository inventory.

Do not make the host adapter depend on the entire legacy `ky_billing` package or expose its internal barrel. The next source migration must first extract one minimal, deliberate Billing presentation/application surface with explicit dependencies and host-injected ports. Keep the existing legacy route tree as a compatibility surface until consumers and saved route references are traced.

## Target adapter shape

Proposed optional package: `modules/finance/ky_billing_plugin/`.

Its initial scope is deliberately narrow:

1. Implement one stable plugin identity: `andalus.finance.billing`.
2. Register one invoice-workspace view, with a stable plugin-owned view ID.
3. Register one Billing navigation group and one entry targeting that view.
4. Add a dashboard view only when a real, reusable dashboard surface and its host data contract are ready; do not register a demo screen merely to fill navigation.
5. Inject Billing application services, repositories, trusted tenant/legal-entity scope and authorization ports from the host composition root.
6. Keep GoRouter/deep-link bridging outside the plugin adapter until a separate route compatibility design is approved.
7. Depend on the smallest extracted Billing presentation/application package and `alhambra_plugin_api`; never add a dependency from `ky_billing_domain` to Flutter or the plugin API.

The adapter may use Riverpod only if the selected presentation surface actually requires it. Any provider overrides must be composed from host-injected services; a local default/demo provider must not become an authoritative fallback.

## Trust and authorization boundary

- `PluginContext.capabilities.supports` reports capability availability only; it does not grant a permission.
- Navigation context filters do not authorize access.
- Never derive tenant or legal-entity scope from route parameters, a navigation ID, local selector state or invoice payloads.
- The host must inject a trusted authenticated scope provider and an authorization-aware Billing application service.
- Each invoice read and command must enforce scope and permission at the application/service boundary, not only in the widget or navigation contribution.
- Missing scope, authorization service or required Billing capability fails closed.

## Lifecycle and test contract

The adapter integration suite must cover:

- metadata identity and stable, namespaced contribution IDs;
- successful activation and duplicate activation behavior;
- one expected view and navigation entry, with the navigation entry targeting the registered view;
- host context visibility without treating it as authorization;
- duplicate/cross-owner ID rejection;
- cleanup of view, navigation item and navigation group after deactivation;
- cleanup after plugin deactivation throws;
- cleanup after activation partially registers contributions and then fails;
- missing trusted scope/authorization dependencies fail closed;
- invoice workspace cannot load data outside the injected tenant/legal-entity scope.

Use the shared `PluginManager` and real runtime registries in tests. Do not create a second test-only registry or manually clean up contributions in the adapter when the runtime already owns cleanup.

## Compatibility and non-goals

This milestone does not change legacy route names, deep links, browser refresh, back/forward behavior, persisted navigation references, invoice DTOs, legacy doubles, invoice numbering, issue commands, outbox persistence, AR settlement, tax calculation or GL posting.

The adapter is a UI composition boundary, not proof that Billing issuance or persistence is production-ready.

## Implementation exit criteria

Do not mark the adapter implemented until:

- the minimal Billing presentation/application package has a reviewed public barrel and accurate direct dependencies;
- the plugin package manifest uses SDK constraints compatible with the actual host workspace;
- adapter lifecycle and scope/authorization tests pass;
- the host can compose Billing without importing the transitional `alhambra/` application or the legacy `ky_core`/`kaysir` route abstractions;
- the exact Billing domain package separately passes formatting, analysis and tests on the supported Dart SDK matrix.

## Evidence inspected

- `packages/alhambra_plugin_api/lib/plugin_api/plugins/alhambra_plugin.dart`
- `packages/alhambra_plugin_api/lib/plugin_api/plugins/plugin_context.dart`
- `packages/alhambra_plugin_api/lib/plugin_api/views/view_contribution.dart`
- `packages/alhambra_plugin_api/lib/plugin_api/navigation/navigation_contribution.dart`
- `packages/alhambra_plugin_runtime/lib/src/plugins/plugin_manager.dart`
- `packages/alhambra_plugin_runtime/lib/src/plugins/runtime_plugin_context.dart`
- `packages/alhambra_plugin_runtime/lib/src/navigation/navigation_registry.dart`
- `examples/plugin_host_starter/lib/gantt_plugin.dart`
- `examples/plugin_host_starter/test/gantt_plugin_test.dart`
- [Billing host/plugin integration audit M2-D1](BILLING_HOST_PLUGIN_INTEGRATION_AUDIT_M2D.md)

## Validation status

This is a source-backed design contract. No Billing adapter package has been implemented or tested in this milestone. The latest Finance workflow run `49482244576` confirms both `ky_billing_domain` SDK jobs stop at formatting because `test/billing_invoice_money_totals_test.dart` is not formatted; analyzer and tests are skipped. Both `ky_money` jobs pass on Dart 3.12.0 and stable.
