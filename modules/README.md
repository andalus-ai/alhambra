# Module and capability catalog

The [Package & Capability Catalog](../Docs/PACKAGE_CAPABILITY_CATALOG.md) is the repository-wide discovery and registration contract. This page is the human-readable index for source-only module families and module paths, including entries without a Dart package manifest. The structured source-only registry is [modules/catalog.json](catalog.json); keep both in sync. Cross-module composition and dependency evidence is indexed in the [capability relationship graph](../Docs/architecture/CAPABILITY_RELATIONSHIPS_M2.json).

`modules/` is a transitional, heterogeneous source area. It contains legacy application modules, capability candidates, adapters, shared UI, and vertical compositions. A directory is not automatically a package or installable plugin.

## Capability and vertical index

| Area | Classification | Local documentation |
|---|---|---|
| `commerce/` | Commercial capability family and optional POS composition; consumes Product, Payment, Finance, Supply Chain, CRM and Hardware capabilities without taking their ownership | [Commerce module guide](commerce/README.md), [ownership and consolidation M1](../Docs/architecture/COMMERCE_OWNERSHIP_CONSOLIDATION_M1.md), [local rules](commerce/AGENTS.md) |
| `project/` | Project source extracted from this repository by commit `f489d89`; destination transfer is incomplete (destination currently README-only) | [Project architecture](../Docs/capabilities/project/README.md), [Project source extraction recovery M35](../Docs/architecture/project-schedule/PROJECT_SOURCE_EXTRACTION_RECOVERY_M35.md) |
| `finance/` | Organizational family grouping independent financial capabilities, shared primitives, adapters and legacy migration sources; not one package or runtime dependency | [Finance family guide](finance/README.md), [Wallet capability](finance/wallet/README.md), [family/foundation boundaries](../Docs/capabilities/finance/FINANCE_FAMILY_FOUNDATION_BOUNDARIES.md), [local rules](finance/AGENTS.md) |
| `mobility/` | Mobility capability family with reusable Ride contracts and a Passenger host | [Mobility family guide](mobility/README.md), [Ride package](mobility/ride/README.md), [Passenger host](mobility/passenger_app/README.md), [local rules](mobility/AGENTS.md) |
| `payment/` | Optional Payment capability with provider-neutral core, Flutter UI and separately selectable provider adapters | [Payment family guide](payment/README.md), [Core](payment/core/README.md), [UI](payment/ui/README.md), [Stripe Flutter adapter](payment/adapters/stripe_flutter/README.md), [local rules](payment/AGENTS.md) |
| `dashboard/` | Optional presentation contribution; not a mandatory shell | [UI/Home/Admin documentation](../Docs/capabilities/README.md#ui-layouts-home-and-admin) |
| `admin/` | Transitional administration presentation contribution; consumes the canonical `AdminShell` from `packages/alhambra_ui`, not a second shell or authorization owner | [Admin module guide](admin/README.md), [UI/Home/Admin documentation](../Docs/capabilities/README.md#ui-layouts-home-and-admin) |
| `tools/ky_layout_builder/`, `tools/layout_builder/` | Layout-builder source trees under consolidation audit; not yet a verified shared package/plugin boundary | [Builder ownership M0](../Docs/architecture/LAYOUT_BUILDER_FOUNDATION_AUDIT_M0.md), [shared contracts M1](../Docs/architecture/LAYOUT_BUILDER_CONTRACTS_M1.md), [consumer and compatibility audit M2](../Docs/architecture/LAYOUT_BUILDER_CONSUMER_AUDIT_M2.md), [architecture and package ownership M3](../Docs/architecture/LAYOUT_BUILDER_ARCHITECTURE_M3.md), [tooling rules](tools/AGENTS.md), [local guide](tools/ky_layout_builder/README.md) |
| `hardware/` | Optional device integration and legacy hardware sources | [Hardware ownership audit](../Docs/HARDWARE_MODULE_CONSOLIDATION_M1B.md) |
| `distribution/` | Vertical/product composition candidate | [Capability documentation map](../Docs/capabilities/README.md) |
| `farmer/` | Vertical/product composition candidate | [Capability documentation map](../Docs/capabilities/README.md) |
| `fnb/`, `coffee/` | Food and beverage vertical family; Restaurant and Kitchen compose shared Commerce/Inventory/Finance capabilities | [F&B family guide](fnb/README.md), [F&B ownership and consolidation baseline](../Docs/FNB_MODULE_CONSOLIDATION_M0.md), [source audit M1](../Docs/FNB_MODULE_CONSOLIDATION_M1.md), [local rules](fnb/AGENTS.md) |
| `security/` | Security capability candidate | [Identity/security documentation](../Docs/capabilities/README.md#identity-security-and-authorization) |
| `survey/` | Capability candidate | [Capability documentation map](../Docs/capabilities/README.md) |
| `gallery/`, `household/`, `job/`, `consul/`, `tools/`, `common/` | Legacy or shared areas requiring ownership review before extraction | [Module organization rules](AGENTS.md) |

This table is a navigation aid, not a claim that every listed folder is a standalone package, supported plugin or independently releasable product.

## Registration requirements

- Keep [catalog.json](catalog.json) synchronized with this index. It records stable IDs, exact source paths, classification, owner, status, purpose and documentation links; CI validates path existence and identity uniqueness.

- Register every independently meaningful source-only module or capability family here, even when it has no `pubspec.yaml`.
- Register every `pubspec.yaml` package, including manifests under `modules/`, in the [machine-readable package inventory](../Docs/architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.json). A package inside a listed family is not automatically registered unless its exact manifest path is present there.
- For a new family, add its path, classification, canonical owner, concise purpose, manifest status, local docs and unresolved ownership caveats. For a package, update its exact path and ownership metadata in the package inventory.
- Update this index and the package inventory in the same PR as creation, extraction, rename, removal or ownership/lifecycle change. Keep stable IDs and links when paths change; record compatibility aliases and migration notes.
- Before adding anything, search the [central catalog](../Docs/PACKAGE_CAPABILITY_CATALOG.md) and reuse the canonical owner unless a documented boundary proves a new owner is required.

## How to add module documentation

For a capability with meaningful independent ownership, add or maintain a local README describing purpose, ownership, public entry points, required/optional dependencies, host composition, verification and links to detailed design documents. Add a local AGENTS.md only when the capability needs rules that differ from repository-wide guidance.

Keep implementation details and long architecture documents in the capability documentation area, not in this catalog or the repository root README. See [documentation structure](../Docs/DOCUMENTATION_STRUCTURE.md).

## Consolidation rules

- Follow the repository-wide [reuse-first implementation policy](AGENTS.md): search for and extend canonical existing owners before creating new modules or duplicate implementations.
- Classify the directory before changing it: capability, presentation contribution, adapter, vertical/product pack, legacy host, or shared primitive.
- Keep capabilities independently selectable; verticals compose capabilities rather than fork domain ownership.
- Do not treat a folder or pubspec.yaml as proof of plugin readiness.
- Trace imports, exports, routes, providers, persisted data and consumers before moving or deleting code.
- Preserve compatibility facades until migration evidence supports removal.
