# Admin module

Status: **legacy administration presentation contribution under consolidation**.

## Purpose

This source-only module contains the transitional Admin presentation implementation. It is intended to provide reusable administration page composition for independently selected Alhambra capabilities; it is not a product application, identity provider, authorization engine, dashboard data service or plugin runtime.

## Canonical ownership and reuse

- **Application frame and Admin shell:** `packages/alhambra_ui` owns `AdminShell`, `AdminShellConfig`, `AdminContentLayout`, shared `AppShell`, shell state/controller, navigation presentation, responsive layout, theme and neutral UI components. New Admin compositions must use this public API rather than create another shell.
- **Dashboard:** `packages/alhambra_ui` owns dashboard presentation contracts; `modules/dashboard` remains an optional dashboard contribution. Admin must not fork dashboard metrics, sections or composition.
- **Identity and workspace:** use the existing optional identity/workspace packages and host-provided presentation data. Do not import app-local user models or make a specific auth provider mandatory.
- **Authorization:** the host supplies trusted navigation and already-authorized presentation slots. Visibility is not authorization; every operation must be authorized by the owning service/backend.
- **Domain screens:** Finance, Commerce, Supply Chain, Inventory, Warehouse, Fulfillment and other capabilities own their own models, policies, data access and feature screens. Admin only composes their widgets/read models through host-owned integration.
- **Design system:** use `package:alhambra_ui/alhambra_ui.dart` and canonical `AH*` primitives. Do not add renamed wrappers or duplicate theme/token systems.

## Intended composition

A host constructs `AdminShellConfig` with a `ShellConfig` (branding, trusted navigation and host actions) and optional slots for overview, organization, identity/access, module administration, audit and operations. It then renders `AdminShell` from `alhambra_ui`. Slots are independent: products provide only the sections they actually ship.

The Admin module must not own authentication/session retrieval, tenant selection, permissions, route policy, persistence, notification delivery, analytics fetching, module activation or operational commands. Those are host or capability responsibilities injected as presentation inputs and callbacks.

## Canonical host integration (M2)

New hosts should construct `AdminShellConfig` and pass it to `AdminScreen(config: ...)`. The screen delegates directly to the shared `AdminShell` in `alhambra_ui`; it does not create a second scaffold, sidebar, header or navigation state.

```dart
AdminScreen(
  config: AdminShellConfig(
    shell: ShellConfig(
      title: 'Administration',
      navigationSections: trustedAdminNavigation,
    ),
    overview: organizationOverview,
    identityAccess: identityAccessScreen,
    moduleAdministration: moduleManagementScreen,
  ),
  navigationService: hostNavigationService,
)
```

The host owns `trustedAdminNavigation`, the authorization decision behind it, the route adapter and each supplied feature widget. `NavigationItem.requiredPermission` is descriptive metadata, not a substitute for server-side authorization. Supply a `ShellController` only when selection state must be coordinated with another host surface; otherwise the shared shell owns its controller lifecycle.

The legacy `AdminScreen(body: ...)` form remains as a deprecated migration bridge. Do not add new consumers to it. It retains the old app-coupled header/sidebar/footer until consumer tracing and migration are complete. Supplying both `config` and `body` is rejected by an assertion.

## Transitional source and known risks

The existing `screens/admin_layout.dart` and adjacent widgets are legacy app-coupled code. They currently reference app-local auth/user and notification implementations, a hard-coded demo identity, a separate sidebar/theme state model, and a dashboard import from another legacy module. Treat these as migration candidates, not canonical contracts. Keep compatibility while tracing imports, exports, routes, providers, persisted preferences and consumers; do not bulk-delete or move them based on folder names.

The first compatibility correction ensures a missing body does not crash and avoids rendering the desktop sidebar alongside the mobile drawer. Further migration should replace legacy shell state with the shared shell controller and remove app-local service dependencies only after consumer and route tracing.

## Adoption and readiness

- Classification: presentation contribution / transitional legacy module.
- Package manifest: none; this directory is source-only.
- Public package API: none established by this folder.
- Plugin readiness and standalone releaseability: not established.
- Host composition: required; host owns identity, authorization, routing, data, localization, persistence and lifecycle.
- Verification: run the host integration test at `alhambra_app/test/modules/admin/admin_screen_test.dart`, the relevant Flutter analyzer/tests, and repository catalog checks. The source-only module has no independent package test target.

## Migration sequence

1. Establish shared `AdminShell` as the only canonical shell and document ownership (this increment).
2. Audit consumers of `AdminScreen`, sidebar/header providers, notification providers and account widgets; record compatibility requirements.
3. Migrate host compositions to `AdminShellConfig` and host-injected navigation/slots.
4. Replace app-local user/auth/notification dependencies with narrow host-owned presentation inputs and callbacks.
5. Add widget tests for narrow/wide layouts, absent optional slots, keyboard/focus/accessibility, RTL, text scaling and theme modes.
6. Remove legacy files only after import, route, provider, persistence and consumer evidence proves the compatibility surface is unused.

## Verification

From the repository root:

```sh
python scripts/architecture/check_package_catalog.py
python scripts/architecture/check_capability_relationships.py
```

For Flutter source changes, run the relevant host/module analyzer and widget tests using the repository's supported Flutter SDK. Do not infer platform support from source presence or widget tests alone.


## Legacy compatibility boundary (M3)

The legacy header no longer imports the application's user model or auth provider and no longer fetches a profile itself. Consumers may pass a host-owned `accountMenu`, extra `actions` and a title to `AdminHeader`; new integrations should put actions in `ShellConfig.actions` instead. The legacy sidebar accepts an explicit title and logo and uses neutral Administration branding by default. Its remaining route fallback is transitional; new hosts provide navigation through the shared shell.

The legacy sidebar/theme providers remain only for the deprecated body-only composition. They are not shared shell state and must not be used by new module integrations. Notification delivery, profile retrieval and account actions remain host responsibilities.


## Navigation contributions (M4)

The shared contracts in `packages/alhambra_ui` are the only navigation data model: `NavigationSection` and `NavigationItem`. Admin does not define a second destination model or discover modules from a global registry.

For a new integration, the host assembles trusted sections and passes them through `AdminShellConfig.shell.navigationSections`. Capability modules own the destinations they contribute; the host decides which contributions are installed, visible and authorized. Stable IDs must be globally unique across the composed navigation.

For transitional body-only consumers, `AdminScreen.legacyNavigationSections` accepts the same shared contracts and `navigationService` handles selection. The legacy sidebar no longer imports `FeaturesRegistry` or reads global feature routes. Its GoRouter route fallback exists only for old hosts that do not yet inject a `NavigationService`; new integrations should always inject the service.

`AdminNavigationComposer.compose` merges sections by stable section ID, preserves host/contribution order, appends module items to matching sections, removes empty sections and rejects conflicting section labels or duplicate/blank item IDs. It is a deterministic composition helper, not a runtime registry, permission evaluator or route owner.

Example:
A host assembles trusted sections and passes them through `AdminShellConfig.shell.navigationSections`. Capability modules own the destinations they contribute; the host decides which contributions are installed, visible and authorized. Stable item IDs must be globally unique across the composed navigation.

For transitional body-only consumers, `AdminScreen.legacyNavigationSections` accepts the same shared contracts and `navigationService` handles selection. The legacy sidebar no longer imports `FeaturesRegistry` or reads global feature routes. Its GoRouter fallback exists only for old hosts that do not yet inject a `NavigationService`; new integrations should inject the service.

`AdminNavigationComposer.compose` merges sections by stable section ID, preserves host/contribution order, appends module items to matching sections, omits empty sections and rejects conflicting section labels or duplicate/blank IDs. It is a deterministic composition helper, not a runtime registry, permission evaluator or route owner.

```dart
final navigation = AdminNavigationComposer.compose(
  hostSections: hostNavigation,
  contributions: [
    commerceAdminNavigation,
    financeAdminNavigation,
    warehouseAdminNavigation,
  ],
);

AdminScreen(
  config: AdminShellConfig(
    shell: ShellConfig(
      title: 'Administration',
      navigationSections: navigation,
    ),
  ),
  navigationService: hostNavigationService,
)
```

The deprecated `AdminScreen(body: ...)` path defaults to no navigation unless the host explicitly supplies `legacyNavigationSections`. The host integration and composer contract tests live under `alhambra_app/test/modules/admin/` because `modules/admin` is source-only and has no independent Flutter package test target. This avoids silently coupling the reusable module to a product-wide registry. Migrate legacy callers to host contributions before removing the compatibility path.


## Admin presentation profiles (M5)

`AdminShellConfig.style` selects one of three named presentation profiles. All profiles use the same `AdminShell`, host-owned navigation, capability slots and shared `AppShell`; they are not separate Admin implementations.

| Profile | Intended use | Content arrangement |
| --- | --- | --- |
| `AdminVisualStyle.defaultStyle` | Recommended general-purpose experience | Balanced adaptive layout; uses two columns when there is enough width and supporting content. |
| `AdminVisualStyle.standard` | Conventional business administration | Readable single-column flow with a more generous content gutter and a 1200 px maximum canvas. |
| `AdminVisualStyle.advanced` | Dense operational or enterprise workspace | Wider canvas, tighter spacing and a two-column composition on sufficiently wide screens. |

Example:

```dart
AdminShellConfig(
  shell: ShellConfig(title: 'Administration'),
  style: AdminVisualStyle.advanced,
  overview: overviewWidget,
  moduleAdministration: modulesWidget,
  operations: operationsWidget,
)
```

`AdminLayoutMode` remains an explicit content-arrangement override for hosts that need to force a single or two-column flow regardless of the selected profile. Profiles only affect presentation; they do not change authorization, navigation ownership, feature availability, data density inside contributed widgets or responsive breakpoints owned by the shared UI shell. The default profile preserves the previous behavior for existing consumers.

## Profile-aware navigation and workspace framing (M6)

The three Admin profiles now select a navigation presentation from the shared `AdaptiveScaffold`; they do not introduce a second navigation renderer.

| Admin profile | Navigation presentation | Wide-screen sidebar |
| --- | --- | --- |
| `defaultStyle` | Existing adaptive bottom navigation / rail / sidebar behavior | Shared default width |
| `standard` | Persistent, fully labeled navigation on medium and wide screens | 288 px |
| `advanced` | Dense persistent navigation with compact destinations and optional item badges | 248 px |

Compact screens continue to use the shared bottom navigation so the experience remains usable on phones. Standard and Advanced retain visible navigation on medium screens instead of collapsing to a narrow rail. Hosts can still use `AppShell` directly and select its `AdaptiveNavigationStyle` without depending on Admin.

The shared shell owns rendering and selection; Admin only maps its named profile to a shared navigation style. Stable destination IDs, host navigation callbacks and authorization boundaries are unchanged. Navigation badges are presentation hints only and must not communicate access grants or replace authoritative state.
