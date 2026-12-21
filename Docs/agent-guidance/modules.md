# Capability, module and reuse guidance

Alhambra supports many independently composed products. A host may select Commerce only, POS only, Project only, Project + Finance or another explicit capability set. Never assume one universal product bundle.

## Classify before changing

Treat `modules/**` as a heterogeneous legacy area. A directory may be a source-only feature, nested Dart package, standalone legacy app, vertical/product pack, UI contribution, platform adapter or shared primitive. A `pubspec.yaml` alone does not make it an Alhambra plugin.

Classify the target as:
- **Capability:** cohesive domain/application capability independently selectable.
- **Presentation contribution:** screens/widgets/views consuming host-owned data and commands.
- **Adapter:** optional platform, device, persistence, networking or external-service integration.
- **Vertical/product pack:** composes capabilities for a business context without forking domain ownership.
- **Legacy host/application:** app shell, route wiring, global providers or persistence composition.
- **Shared primitive:** genuinely domain-neutral UI/utility without product policy.

Record uncertain ownership as an audit question. Do not silently relocate it.

## Mandatory catalog discovery and registration

Before implementation, read the [Package & Capability Catalog](../PACKAGE_CAPABILITY_CATALOG.md), run [the discovery CLI](../../scripts/architecture/discover_capabilities.py) for relevant terms, and search both its machine-readable package inventory and the [source-only module index](../../modules/README.md). The catalog is the required discovery reference; do not rely on memory, folder names or an isolated README. Also inspect the [capability relationship graph](../architecture/CAPABILITY_RELATIONSHIPS_M2.json) to find documented providers, consumers, compositions, dependencies, adapters and host requirements. Treat candidate/review-required edges as audit leads, not confirmed contracts. For product planning, consult the [composition profile contract](../architecture/PRODUCT_COMPOSITION_PROFILES_M3.json); do not convert planning profiles into package dependencies without source and host-contract verification.

- Every tracked `pubspec.yaml` must be registered by exact path in the package inventory.
- Every independently meaningful source-only module/family must be registered in `modules/README.md` with classification, owner, purpose, manifest status, documentation and known caveats.
- Register additions, removals, renames, ownership/lifecycle changes and new package manifests in the same PR as the implementation change.
- Keep ownership confidence and plugin/readiness claims evidence-based. Unknown information remains explicitly unknown/review-required.
- Include a **Catalog and reuse** section in every package/module implementation PR.
- Update the relationship graph in the same PR when a package/module begins or ceases to provide, consume, compose, depend on, replace or extend another capability, or when host requirements change. Cite tracked evidence for every edge; do not infer edges from names or directory proximity.

## Mandatory reuse-first decision

Before adding, extracting, renaming or replacing a capability, search the whole repository and inspect its nearest instructions, README, public barrel, package manifest, tests and consumers. Do not start by creating a package, model, service, controller, widget, provider, route, persistence table or plugin contract.

Record these decisions in the PR:

1. **Existing owner:** canonical module/package and exact public API/model/service/widget/adapter/plugin contract to reuse.
2. **Composition:** how the target consumes it through public APIs or narrow host-injected ports. Never import another module's private `src/` files or persistence entities.
3. **Gap:** concrete missing behavior that configuration, composition, extension points or compatibility adapters cannot meet.
4. **New ownership:** create a new implementation only when no suitable owner exists or a documented domain boundary proves ownership is distinct.
5. **Lifecycle:** versioning, migration, compatibility, tests and deprecation/removal evidence for replaced implementations.

Reuse is not permission to create cyclic dependencies or couple unrelated products. Keep one canonical owner; integrate through stable contracts, host adapters, events or read models. Extend the existing owner or add an adapter/contribution there rather than cloning it. If ownership is unclear, stop and record the ambiguity.

Every implementation PR includes a concise **Reuse and ownership** section listing inspected modules, reused canonical owners, integration contracts and justification for intentionally new capabilities.

## Product composition rules

- Optional capabilities must not become mandatory dependencies of neutral foundations or unrelated product profiles.
- POS is a terminal composition over shared Product/Catalog/Cart/Checkout/Order/Payment/Inventory contracts; it must not become a second owner of those domains.
- Supply Chain/Inventory can be composed by Commerce, F&B, warehouse and other products without making those products dependencies of Inventory.
- Vertical packs such as F&B, Farmer or Distribution compose reusable capabilities and host adapters.
- Home/Admin/Workspace are reusable shells. Dashboard and other feature screens are optional contributions.
- A host may consume a capability's ports without using its default UI.
- Device integrations are optional; provide no-hardware or unsupported states where appropriate.
- Keep shared business aggregates/policies in their canonical capability owner. Product packs compose them and do not fork domain models.

## Plugin boundary

- Reuse existing `alhambra_plugin_api`, `alhambra_plugin_runtime`, `alhambra_plugin_host` and `alhambra_sdk` contracts, including `AlhambraPlugin`, `PluginMetadata`, `PluginContext`, `PluginPackageManifest` and contribution registrars. Do not introduce a parallel module manager, manifest schema, lifecycle coordinator or contribution registry.
- Plugin implementations are trusted compiled Dart code selected by the host. Do not imply downloaded code execution or sandbox isolation.
- Keep plugin contracts independent of the transitional `alhambra/` app, global Riverpod providers, GoRouter configuration, app service locators and persistence entities.
- Inject narrow read/command ports and immutable DTOs. The host owns concrete services, trusted identity/tenant scope, authorization, routing, persistence and deployment composition.
- Activation cleans up partial registrations on failure; deactivation releases plugin-owned resources idempotently.

## Consolidation safety

Before moving or deleting files, search import/export/part references, route names/deep links, provider registrations, generated code, persisted keys/JSON fields and tests.

- Distinguish identical blob content from semantic duplication. Placeholder files, status artifacts, generated metadata and compatibility aliases are not evidence of a shared domain model.
- Do not create a package for every screen/folder. Split only when ownership, dependency direction, independent adoption or release lifecycle warrants it.
- Prefer additive migrations and compatibility exports/adapters. Document deprecation windows and removal evidence.
- Keep package manifests explicit about supported Dart/Flutter range, version, publication policy, dependencies, assets, platform support and tests.
- Never bulk-move/delete legacy files based only on directory names, matching filenames or hashes.
- For each migration record owner, public API, required/optional capabilities, host ports, package dependencies, plugin readiness, tests, risks and retirement criteria.

## Local guidance

Read [modules/AGENTS.md](../../modules/AGENTS.md) before changing anything under `modules/**), plus the nearest package/module `AGENTS.md`. Update the module inventory and local README when ownership or adoption changes.

Canonical references: [Package & Capability Catalog](../PACKAGE_CAPABILITY_CATALOG.md), [capability map](../capabilities/README.md), [module inventory](../../modules/README.md), [component/module consolidation](../COMPONENT_MODULE_CONSOLIDATION.md), [modular product composition](../MODULAR_PRODUCT_COMPOSITION_M0.md).
