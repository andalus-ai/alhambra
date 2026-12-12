# Component Module Consolidation Baseline

Status: M0 inventory and architecture baseline. This document records the current
state of the newly added `design_system/components/` tree and defines the migration
sequence. It does not claim that the components are already valid Alhambra plugins.

## 1. Scope and evidence

The main-branch commit `679c961b1d8d42be5087fe1f4ac151caf405123d`
(`add modules`, 2026-12-12) introduced 300 files beneath
`design_system/components/`. The component directories observed in that change are:

| Component group | Files added |
|---|---:|
| about | 1 |
| account | 9 |
| auth | 15 |
| billing | 7 |
| bingkai | 41 |
| buttons | 1 |
| cart | 3 |
| category | 6 |
| category_screen.dart | 1 |
| chart | 41 |
| chat | 8 |
| checkout | 8 |
| clock | 1 |
| content | 2 |
| dashboard | 25 |
| diagram | 4 |
| discount | 3 |
| ecom | 51 |
| ecommerce | 73 |
| **Total** | **300** |

This is a source-tree inventory, not proof that every group is independently
buildable, maintained, or ready for publication. The root `pubspec.yaml`,
`design_system/pubspec.yaml`, and `design_system/README.md` paths were not
present at the time of inspection. Package ownership and dependency resolution
must be established before treating this tree as a Dart package.

## 2. Findings

### 2.1 Module contract is not a stable Alhambra plugin contract

The inspected module files implement a legacy `Module` abstraction and return
menus, GoRouter branches, routes and a `services()` hook. Their imports do not
show a single consistent Alhambra-owned contract:

- `ecommerce_module.dart` imports `../../core/modules/module_model.dart`.
- `user_module.dart` imports the same relative module model but imports screens
  through `package:kasir/modules/...`.
- `bingkai_module.dart` imports `../../utils/modules/module_model.dart`,
  a different relative contract path.
- Several modules import `package:kayys_components/...`, `package:syirkah/...`
  or `package:kasir/...`.

The module interface and route composition must be migrated behind one
Alhambra-owned public plugin API. Product-specific imports must remain in the
owning product or be replaced with local package imports after ownership is
verified. A generic Alhambra package must not depend on Kasir, Syirkah or another
downstream product.

### 2.2 Duplicate and overlapping domain/presentation ownership

| Overlap | Evidence | Consolidation direction |
|---|---|---|
| Account and authentication | `account/models/user.dart` and `auth/models/user.dart` define near-identical `User` entities; both contain serialization and account/profile fields | Keep identity/authentication contracts in the identity capability; keep account/profile UI as presentation contributions. Never keep passwords in a general profile DTO. |
| Cart | `cart/cart.dart`, `checkout/cart_page.dart`, and `ecommerce/pages/cart/cart_page.dart` all define cart experiences; checkout also embeds `CartModel`, `StoreModel` and `ProductModel` | Establish one commerce cart capability and one cart presentation API. Keep checkout-specific selection/summary screens as consumers, not duplicate cart domain models. |
| Payment | `billing/pages/payment_screen.dart` and `ecom/payment.dart` both implement payment selection/summary screens | Consolidate reusable payment-method and payment-summary presentation. Payment execution, payment state and provider integrations remain injected application/backend responsibilities. |
| Category | `category/category_module.dart` is empty while `category_screen.dart` and `ecommerce/pages/category_screen.dart` represent overlapping category UI | Decide one category presentation owner and expose optional commerce/category contributions through it. Remove the empty placeholder only after references are checked. |
| Dashboard and charts | `dashboard/widgets/gchart/` contains chart components while `chart/` contains a large chart sample/library collection | Separate reusable chart primitives from dashboard compositions. Dashboard consumes chart primitives; avoid a dashboard-to-chart dependency cycle. |
| Module registration | `auth/app_module.dart`, `account/user_module.dart`, `ecommerce/ecommerce_module.dart`, `bingkai/bingkai_module.dart`, and `dashboard/dashboard_module.dart` each define registration differently | Replace ad-hoc module classes with one plugin metadata + contribution registration contract. |
| Profile/about/settings | `account/pages/profile_page.dart` and `about/screens/about.dart` contain app/account settings presentation that should not be required by every host | Make these optional UI contributions; host supplies application metadata and navigation. |

The table identifies candidates, not permission to delete files. Before removal,
trace all imports, route registrations, tests and downstream consumers.

### 2.3 Quality and safety concerns requiring remediation

The inspected source contains examples of:
- hard-coded mock commerce data and display amounts embedded in widgets;
- placeholder callbacks for payment, checkout and authorization controls;
- mutable state and side effects in widget build paths;
- repeated listener registration in a build method;
- swallowed exceptions and asynchronous operations not awaited;
- JSON serialization using quoted property names and stringified values;
- nullable values force-unwrapped in entity equality and serialization;
- direct product/application package imports from generic component modules;
- empty module implementations and commented-out route registrations.

These are examples from inspected files, not an exhaustive scan of all 300 files.
Treat imported source as legacy/reference material until it passes package
analysis, tests, security review and host integration.

## 3. Target architecture

Use three layers:

1. **Alhambra UI primitives** — neutral widgets, tokens, responsive layouts,
   accessibility and presentation DTOs. No product domain entities or backend
   services.
2. **Alhambra plugin contracts/runtime** — plugin identity, version/dependency
   metadata, contribution registration, lifecycle and structured activation
   results. Reuse the existing `alhambra_plugin_api` and
   `alhambra_plugin_runtime`; do not create a second lifecycle system.
3. **Optional component capability packages / host bundles** — coherent,
   independently selectable contributions composed by the consuming app.
   These packages may depend on neutral Alhambra APIs but Alhambra must not
   depend on a downstream product.

Proposed capability ownership (subject to dependency and consumer audit):

| Capability | Responsibility |
|---|---|
| identity/account presentation | login/session/profile UI contributions; trusted identity and authorization remain in the identity provider/backend |
| commerce cart | cart presentation and selection interactions |
| commerce checkout | checkout orchestration UI composed from cart, pricing, promotion and payment contributions |
| payment presentation | payment-method selection and payment summary; no payment execution authority |
| catalog/category | reusable category navigation and category presentation |
| analytics visualization | chart primitives and adapters; no dashboard domain model |
| dashboard | host-composed dashboard layouts that consume chart and other UI contributions |
| media/image editing | image editor and frame tools as an optional capability, with explicit platform dependencies |
| chat/content/diagram | separate optional capabilities only where each has a coherent contract and dependency set |

Do not create a package for every folder. A package is justified only when it
has a cohesive responsibility, independently useful dependency boundary,
public API, tests and a real host consumer.

## 4. Plugin contract requirements

Each component plugin should:
- expose immutable, namespaced plugin metadata and a compatible API version;
- declare required and optional capabilities/dependencies explicitly;
- register contributions through the existing Alhambra plugin API;
- receive host services through narrow injected interfaces or callbacks;
- avoid constructing repositories, network clients, identity providers or
  database connections from widgets;
- own and dispose only resources it creates;
- expose activation failures as structured diagnostics;
- be safe when optional dependencies are unavailable;
- have no import from product-specific application packages.

Menu items and routes are contributions, not a second plugin system. A host
must be able to omit a plugin at compile time. Compiled plugin composition does
not authorize arbitrary downloaded Dart execution.

## 5. Consolidation rules

- One canonical domain contract per concept. Presentation models are explicitly
  named UI DTOs and are not copied domain entities.
- One owner for each shared widget family. Feature screens compose primitives
  rather than copy/paste them.
- Keep cart, checkout and payment separate capabilities with explicit contracts;
  do not collapse distinct business responsibilities into one oversized plugin.
- Authentication and authorization are not account-profile UI concerns.
- Dashboard consumes visualization; visualization must not depend on dashboard.
- Host navigation is injected through Alhambra contribution contracts; components
  must not assume a particular router or shell implementation.
- Keep optional native/platform integrations in adapter packages and declare
  platform support honestly.
- Do not remove legacy implementations until references and host parity are verified.

## 6. Migration roadmap

### M0 — inventory and baseline (this change)
- Record the imported component groups and known overlaps.
- Establish ownership and dependency rules.
- Do not move/delete implementation files before consumers are known.

### M1 — plugin contract adapter
- Select one existing Alhambra plugin API path.
- Define the adapter from component metadata/contributions to the existing
  plugin API; do not duplicate plugin lifecycle.
- Add a minimal sample component plugin and host composition test.
- Document route/menu contribution and dependency failure behavior.

### M2 — duplicate consolidation
- Consolidate account/auth presentation DTOs while delegating trusted identity
  to the identity capability.
- Consolidate cart and payment presentation components.
- Consolidate category and chart primitives.
- Preserve compatibility wrappers only where a real consumer needs them.

### M3 — capability packages
- Extract coherent optional capabilities with their own pubspec, README,
  public exports, tests and dependency declarations.
- Remove imports of `kasir`, `syirkah` and other product package namespaces
  from neutral Alhambra packages.
- Compose selected plugins in the host through explicit compiled bundles.

### M4 — production hardening
- Replace mock data and placeholder callbacks with injected ports.
- Add loading/empty/error states, validation, accessibility and localization.
- Add widget, contract, host-composition and platform integration tests.
- Verify package graph acyclicity and supported SDK constraints.

### M5 — legacy retirement
- Trace all consumers and migration paths.
- Remove deprecated duplicates only after host parity and CI evidence.
- Publish migration notes and update package inventory.

## 7. Acceptance criteria

- [ ] Every published capability has its own valid package manifest and README.
- [ ] Each plugin implements the existing Alhambra plugin API without duplicating
      lifecycle, discovery or recovery semantics.
- [ ] No neutral Alhambra package imports product-specific package namespaces.
- [ ] No duplicate canonical domain model exists for the same concept.
- [ ] Cart, checkout and payment have explicit, non-overlapping ownership.
- [ ] Dashboard depends on chart primitives, not the reverse.
- [ ] Optional capabilities can be excluded from a host bundle.
- [ ] Plugin activation failures are structured and observable.
- [ ] Tests cover plugin metadata, registration, lifecycle, rendering and host
      composition.
- [ ] Legacy code is removed only with consumer and parity evidence.

## 8. Validation status and limitations

This baseline was prepared from the latest commit's changed-file inventory and
targeted source reads. No Flutter/Dart analyzer, formatter, package test, host
build or dependency graph check was run. The component tree did not expose a
root or `design_system/` package manifest at the inspected paths, so no
buildability or package-level test claim is made.

Next implementation work should start by locating the actual host/package
composition root and resolving the legacy `Module` contract before changing
public APIs or moving component source.
