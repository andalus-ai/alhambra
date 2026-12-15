# Billing Host / Plugin Integration Audit — M2-D

**Status:** Source-backed architecture audit and migration decision. No legacy Billing route or persistence behavior is changed in this milestone.

## Executive decision

Billing must integrate with Alhambra's existing plugin API and runtime. Do not add a Billing-specific feature manager, route manager, plugin manifest system or parallel host abstraction.

The current Billing route implementation is still coupled to legacy host packages:

- `billing_features.dart` imports `ky_core/core/features/feature_routes.dart` and `features_base.dart`.
- `billing_route_contract.dart` imports `kaysir/core/features/feature_routes.dart`.
- `billing_route_page_builder_registry.dart` imports GoRouter and constructs MaterialPage instances from GoRouterState.
- `BillingFeatures.registerScreens()` builds a legacy FeatureRoutes tree; it is not an implementation of AlhambraPlugin.

The repository's current plugin API already provides the relevant host-owned contracts:

- `AlhambraPlugin` lifecycle: `activate(PluginContext)` and `deactivate(PluginContext)`.
- `PluginContext.ui.views.register(ViewContribution)`.
- `PluginContext.ui.navigation.registerGroup(NavigationGroup)` and `register(NavigationContribution)`.
- `ViewContribution` receives a BuildContext and owns a host-composed view builder.
- Navigation contributions identify plugin ownership and may point to a registered view with `viewId`.

The Gantt starter plugin and its integration test are a concrete, repository-local example of this composition and owner-scoped cleanup.

## Ownership and boundary findings

| Concern | Current owner / evidence | Decision |
|---|---|---|
| Invoice lifecycle and invoice-specific screens | Billing | Keep in Billing. |
| Host plugin activation and deactivation | `alhambra_plugin_api` / runtime | Billing adapter contributes through this API. |
| Navigation groups and entries | Host plugin navigation registrar | Register stable Billing navigation contributions. |
| View registration and placement | Host plugin view registrar | Register Billing screens as host views. |
| Deep-link/router route execution | Not represented by the inspected NavigationContribution/ViewContribution contracts | Do not pretend a navigation entry is a deep-link route. Audit the host router bridge separately before promising route restoration. |
| Tenant/legal-entity authorization | Trusted host context and Billing application ports | Never infer authority from route query parameters or selected-tenant UI state. |
| Invoice persistence and issue outbox | Billing host-injected adapters (currently demo/in-memory defaults) | Not addressed by this plugin integration audit. |

## Package shell findings

The `ky_billing` root barrel still exports only the generated Calculator placeholder. The package manifest declares Flutter only, while the source graph/manual review identifies imports of Riverpod, GoRouter, intl, ky_core and kaysir. The repository-wide package inventory did not identify local package manifests named `ky_core` or `kaysir`.

Do not guess pub.dev versions or invent replacement packages. Before repairing the manifest, classify every imported URI as:

1. a real local package with a canonical path and owner;
2. a verified hosted package with an approved version constraint;
3. a legacy import to be removed behind a deliberate migration;
4. a generated/test-only dependency.

The source package is large and mixes invoice domain models, application providers, UI, route diagnostics, commerce-like product/cart/checkout workflows and unrelated business-domain release/relief workspaces. A broad export barrel would freeze this mixed implementation as a public SDK and is not acceptable.

## Target integration shape

1. Keep `ky_billing_domain` Flutter-independent and dependent only on shared `ky_money`.
2. Keep invoice lifecycle/application contracts in Billing-owned packages; keep Flutter/Riverpod UI and GoRouter-specific presentation in UI/adapter layers.
3. Add a thin optional Alhambra host adapter only after the package shell and actual host view lifecycle are verified. The adapter implements `AlhambraPlugin`, registers a Billing navigation group, registers stable view IDs and binds navigation entries to those view IDs.
4. Use stable namespaced IDs, for example `andalus.finance.billing` for plugin ownership and `andalus.finance.billing.*` for view/navigation contributions. Verify IDs against the full repository before implementation.
5. Use host-provided trusted scope and application ports. Do not treat a route path, query parameter, local tenant selector or UI state as authorization.
6. On deactivation, rely on the runtime's owner-scoped contribution cleanup and test that views, navigation entries and groups disappear. Do not maintain a second registry that can drift from runtime state.
7. Keep legacy FeatureRoutes and GoRouter behavior behind compatibility adapters until every route, deep link, caller and saved navigation reference is accounted for.

## Migration gates

### Gate A — source and dependency inventory

- Enumerate all package imports in `ky_billing/lib/**` and `test/**`.
- Resolve each import to a real local package, verified hosted dependency or legacy removal.
- Trace all direct imports, exports, `part` directives, generated code, routes, provider registration and package consumers.
- Do not add dependencies merely to silence the analyzer; no invented `ky_core` or `kaysir` package coordinates.

### Gate B — host composition prototype

- Implement a separate optional host adapter or a clearly isolated adapter layer; do not make the pure domain package depend on plugin APIs.
- Register the smallest useful Billing surface first (invoice workspace / dashboard) through host views and navigation.
- Inject required Billing repositories, tenant/legal-entity context and authorization through explicit host ports.
- Add plugin lifecycle tests covering activation, duplicate registration behavior, navigation/view ownership, deactivation cleanup and missing capability handling.
- Verify mobile, desktop and web presentation through host-owned layouts; the plugin must not assume a single shell layout.

### Gate C — route and compatibility bridge

- Decide how deep links, browser refresh, back/forward, route parameters, saved navigation state and legacy GoRouter pages map into host navigation.
- Preserve old route names/paths during the compatibility window where required.
- Reject unknown route identities and malformed scope context; never silently fall back to an unrelated Billing screen.
- Add host integration tests for navigation restoration and authorization checks before retiring FeatureRoutes.

### Gate D — public API and release readiness

- Replace the Calculator-only root barrel only with a reviewed set of stable public contracts.
- Keep internal widgets, providers, route diagnostics and demo commerce UI out of the public domain barrel.
- Declare direct dependencies accurately and validate the package independently.
- Do not claim Billing is a standalone SDK or production-ready until persistence, tenant/legal-entity enforcement, issue idempotency, audit/outbox atomicity and recovery are separately proven.

## Non-goals

This audit does not migrate legacy invoice doubles, issue commands, outbox storage, invoice numbering, AR settlement, tax calculation, GL posting, product catalogue/cart/checkout, or existing route URLs. Those remain separately gated.

## Validation and limitations

This is a source-level audit of the named Billing route files and the existing plugin API / Gantt starter example. It does not prove external consumers, runtime registration paths, persisted navigation state, production authorization or host route restoration. Those require targeted consumer searches and integration tests in the relevant host applications.
