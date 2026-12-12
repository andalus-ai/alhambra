# Modular Product Composition and Module Organization M0

Status: **architecture baseline and repository inventory** (2026-12-12).

This document defines how Alhambra can serve as a reusable foundation for
multiple products with different capability combinations. It records the
current repository structure and establishes safe organization rules. It does
not claim that every legacy module is already an independently installable
plugin.

## 1. Product-composition goal

Alhambra is a neutral Flutter UI and extension foundation. A deployable product
is a host application that selects a compiled set of optional capabilities,
adapters, layouts and presentation contributions.

The same foundation must support, without requiring unrelated modules:

- Commerce-only storefront or back-office product.
- POS-only cashier/terminal product.
- Project-only project management product.
- Project + Finance product.
- Commerce + POS + Inventory + Finance product.
- Vertical products such as coffee/F&B, farmer, distribution or household.
- Larger enterprise products that combine several of the above.

A product profile is a host-owned composition manifest, not a new product
framework inside Alhambra. The host owns its application identity, enabled
capability set, plugin bundle, trusted services, authorization policy, routes,
branding and deployment configuration.

## 2. Current repository shape

The repository currently has three different concepts that must not be
conflated:

1. **Foundation packages** under packages/: neutral UI/core contracts,
   plugin API/runtime/SDK and optional adapters/services.
2. **Legacy feature modules** under modules/: application-facing feature
   trees. Their presence does not prove they are standalone packages or plugins.
3. **Transitional host application** under alhambra/: a concrete Flutter
   application with legacy wiring. It is not the reusable package boundary.

The current top-level legacy module groups are:

| Group | Initial classification | Organization direction |
|---|---|---|
| commerce | Domain capability family | Split into independently selectable catalog, cart, checkout, order, POS and channel contributions; keep POS as a composition, not a duplicate commerce domain. |
| finance | Domain capability family | Separate accounting, billing, cash and wallet capabilities only where ownership/contracts are distinct; share canonical money/currency contracts. |
| project | Domain capability family | Project core, management, Gantt, Scrumboard, proposal, meeting and construction extensions; preserve project-specific ownership rules. |
| distribution | Business capability / vertical candidate | Depend on shared commerce, inventory, logistics and finance contracts; do not duplicate them. |
| farmer | Business vertical candidate | Compose farmer-specific workflows over shared commerce, catalog, logistics and finance capabilities. |
| coffee, fnb | Business vertical / product packs | Compose catalog, POS, ordering, inventory and finance; avoid a second POS or product model. |
| household, job, consul | Domain or vertical candidates; ownership needs audit | Establish bounded responsibility and consumers before package extraction. |
| survey | Optional domain capability | Provide reusable survey contracts and UI contributions; host supplies persistence and identity. |
| security | Optional platform capability / adapters | Keep policy and trusted enforcement in owning services; UI visibility is never authorization. |
| hardware | Optional device integration capability | Isolate platform/vendor adapters from generic UI and business workflows. |
| dashboard | Reusable presentation composition | Dashboard is a feature contributed to Home/Admin/Workspace shells, not a mandatory application shell or domain owner. |
| common | Legacy shared components | Audit each item; move truly neutral primitives to the correct foundation package and domain-specific pieces to their owner. Avoid a catch-all shared package. |
| tools | Optional authoring/admin capabilities | Compose independently; keep generic layout/menu authoring contracts separate from product-specific tools. |
| gallery | Optional media/presentation capability | Establish API, platform requirements and lifecycle before extraction. |

This classification is provisional. Folder names are not evidence of clean
ownership. Before moving or deleting code, inspect manifests, imports, routes,
serialization, tests and downstream consumers.

## 3. Target architecture and dependency direction

Use the following dependency direction:

~~~text
Product host / deployment
  ├── Product profile (host-owned composition)
  ├── Compiled plugin bundle(s)
  │     ├── Domain capability plugins
  │     ├── Vertical/product composition plugins
  │     └── Optional UI/device/integration adapters
  ├── Host-owned ports and trusted service adapters
  └── Alhambra foundation
        ├── alhambra_core
        ├── alhambra_ui
        ├── alhambra_plugin_api
        ├── alhambra_plugin_runtime
        ├── alhambra_plugin_host (optional host lifecycle composition)
        └── alhambra_sdk
~~~

Rules:

- Product hosts depend on Alhambra and selected capability packages. Alhambra
  foundation packages must not depend on product modules.
- Capability plugins depend on stable Alhambra contracts and narrow injected
  ports, not the transitional alhambra/ app, its global providers, router or
  service locator.
- Vertical/product packs depend on reusable capability contracts and compose
  them; they must not fork their domain models.
- UI contributions are optional. A host may use a capability's services/API
  without adopting its default screens, or adopt UI contributions in a
  different shell/layout.
- Keep package dependency graphs acyclic. Use a host adapter when two
  capabilities need integration; do not create peer-to-peer cycles.
- Use the existing plugin API/runtime and contribution registries. Do not
  introduce a second module manager, plugin manifest, navigation registry or
  lifecycle coordinator.
- Plugin implementations are compiled trusted Dart code selected by the host.
  This is not arbitrary downloaded-code execution or a sandbox boundary.
- Capability declarations and navigation visibility are not authorization.
  The owning backend/service enforces access and tenant/workspace scope.

## 4. Product profiles

The host should declare the exact composition it intends to ship. Illustrative
profiles (IDs and package names are examples, not existing published bundles):

| Product profile | Required composition | Optional composition |
|---|---|---|
| commerce_standalone | Commerce catalog/order/cart/checkout contracts and selected UI | Payment, promotion, fulfillment, analytics |
| pos_standalone | POS terminal experience + shared catalog/cart/checkout/order ports | Payment adapters, scanner/printer/cash drawer, offline sync |
| project_standalone | Project core + selected project management/Gantt/board UI | Proposal, meeting, analytics |
| project_finance | Project profile + finance/billing integration adapter | Budget views, cashflow and reporting |
| fnb_business | Commerce + POS + catalog + order + inventory/fulfillment integration | Loyalty, workforce, analytics, hardware |
| enterprise_suite | Explicitly selected capabilities across domains | Additional packs/adapters per deployment |

A profile is a composition choice, not a monolithic dependency. Avoid one
umbrella package that imports every module merely to simplify setup.

## 5. Module/package organization rules

A capability package is justified when it has:

- One coherent owner and responsibility.
- A stable package name, public barrel and documented API.
- Versioned plugin metadata and capability requirements where it is a plugin.
- Explicit required and optional host ports.
- No dependency on legacy app-global state or product-specific packages outside
  its intended composition boundary.
- Tests for domain/presentation behavior, plugin lifecycle and host integration.
- A clear dependency and compatibility policy.

Do not create a package for every screen or directory. Keep a cohesive capability
together when it shares ownership and release lifecycle. Split only when the
dependency boundary, ownership, independent use or release lifecycle warrants it.

Recommended logical organization (not a mandate to immediately move every file):

~~~text
packages/
  foundation/
    alhambra_core
    alhambra_ui
    alhambra_plugin_api
    alhambra_plugin_runtime
    alhambra_plugin_host
    alhambra_sdk
  adapters/
    data_*
    network_*
    identity_*
    hardware_*
  capabilities/
    commerce_*
    finance_*
    project_*
    survey_*
  product_packs/
    fnb_*
    farmer_*
    distribution_*
examples/
  products/
    commerce_standalone/
    pos_standalone/
    project_standalone/
    project_finance/
~~~

The existing flat packages/ layout can remain during migration. Logical
ownership and dependency rules matter before physical folder reshuffling.

## 6. Home, Admin, Workspace and Dashboard

Home/Admin/Workspace are reusable host shells. They select layout presets and
regions from host configuration and registered plugin contributions.

Dashboard is one optional contribution within those shells. It must not be
required for a POS-only, commerce-only or project-only product. A host can
choose no dashboard, one dashboard, or several dashboards (for example,
operations, finance and project dashboards) without changing the shell API.

Navigation, views, actions, settings, dashboard cards and shell regions should
be contributed through the existing registries and resolved by the host.
Contributions must be owner-scoped and removed on plugin deactivation. Hosts
must preserve deterministic ordering and handle stale selections.

## 7. Migration sequence

- **M0 — Organization baseline (this document):** classify current module
  families, define product profiles, ownership/dependency rules and migration
  safety gates.
- **M1 — Module inventory and dependency audit:** enumerate every module's
  manifests, public exports, imports, routes, duplicate candidates and current
  plugin readiness; identify app-only legacy modules.
- **M2 — Composition manifest and examples:** define a host-owned typed product
  composition model and runnable minimal hosts for commerce-only, POS-only,
  project-only and project+finance. Reuse existing plugin/runtime APIs.
- **M3 — Foundation dependency hygiene:** remove optional product/module
  dependencies from neutral packages and the generic host starter; add
  architecture tests for forbidden dependency directions.
- **M4 — Capability extraction:** migrate one vertical slice at a time, starting
  with the smallest low-risk capability and preserving compatibility facades.
- **M5 — Product packs and integration adapters:** compose verticals and
  cross-capability workflows without duplicate domain ownership.
- **M6 — Legacy retirement and release governance:** remove deprecated paths
  only after consumer migration, conformance coverage and package release
  evidence.

## 8. Acceptance criteria

- A host can compile and run with only its selected capability packages.
- Commerce-only, POS-only, Project-only and Project+Finance examples have
  distinct dependency graphs and no unrelated feature imports.
- Removing an optional plugin removes its navigation/views/resources without
  affecting unrelated plugins.
- No domain model or persistence owner is duplicated merely to make a plugin
  standalone.
- Foundation packages remain product-neutral and presentation-only where
  specified.
- Architecture tests detect forbidden imports and dependency cycles.
- Each migration preserves routes, serialized data and public import
  compatibility until the deprecation window ends.
- Documentation distinguishes implemented, validated, transitional and
  proposed behavior.

## 9. Current limitations

This M0 is a repository-level architecture baseline based on the current
module/package directory structure, repository README and existing module
guidance. It is not a complete source-level dependency or duplicate audit.
The existing modules/ trees remain legacy application modules until each
capability passes its extraction and host-composition gates. The transitional
alhambra/ application still has a broad dependency set and should not be
treated as evidence that a minimal product host is already possible.
