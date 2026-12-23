# Alhambra agent instructions

These instructions apply to the entire repository. Read this file first, then follow the linked guidance and the nearest applicable local `AGENTS.md`. More-specific instructions may add constraints but must not weaken repository-wide architecture, security, compatibility or validation policies.

## Mission and non-negotiable policies

Alhambra is a neutral, reusable Flutter UI and extension foundation—not a product application or agent runtime.

- Product applications depend on Alhambra; Alhambra must not depend on downstream products.
- Keep neutral foundation, optional shared infrastructure, independently selectable domain capabilities and product/application composition as separate ownership layers.
- Keep optional capabilities optional. Product hosts select only the capabilities they ship; never assume a universal product bundle.
- Reuse the canonical owner before creating a package, model, service, controller, widget, provider, route, persistence table or plugin contract.
- Keep domain logic out of presentation components. Separate reusable atomic UI primitives from domain-near composite components; keep UI contributions independently consumable where practical.
- Keep package dependencies acyclic and public contracts stable. Prefer additive changes and document migrations for breaking changes.
- Authorization denies by default. UI visibility, capability declarations, client-supplied tenant/principal values and route aliases are not authorization.
- Plugins are trusted compiled Dart code selected by the host, not downloaded arbitrary code or sandboxed code.
- Recovery planning is read-only. Never automatically retry ambiguous side effects. Never claim durability, cross-process safety or exactly-once behavior without adapter-level evidence.
- Never bulk-move or delete legacy files based only on names, directory structure or hashes. Trace imports, exports, routes, providers, generated sources, persisted formats and consumers first.
- Never weaken architecture checks, security rules or compatibility gates merely to make CI green.

## Required reading by task

Start with [the agent-guidance index](Docs/agent-guidance/README.md), then read only the relevant detailed guidance:

| Task | Required guidance |
|---|---|
| Package boundaries, dependency direction, host composition, public APIs | [Architecture](Docs/agent-guidance/architecture.md) |
| Identity, authorization, plugin lifecycle, recovery, secure storage | [Security](Docs/agent-guidance/security.md) |
| Package/module discovery, registration, reuse, capability relationships and composition | [Package & Capability Catalog](Docs/PACKAGE_CAPABILITY_CATALOG.md), [relationship graph](Docs/architecture/CAPABILITY_RELATIONSHIPS_M2.json), [Modules and reuse](Docs/agent-guidance/modules.md) and [modules/AGENTS.md](modules/AGENTS.md) |
| Dart/Flutter implementation, UI composition, tests, validation | [Engineering](Docs/agent-guidance/engineering.md) |
| ARB catalogs, locale composition, fallback, RTL | [Localization](Docs/agent-guidance/localization.md) |
| CI, SDK compatibility, platform evidence, release | [Operations](Docs/agent-guidance/operations.md) |

For a target under `packages/<package>/`, `modules/<module>/`, `examples/<example>/` or another subtree, read every nearer `AGENTS.md` before editing. Local rules supplement this file.

## Repository map

| Path | Responsibility |
|---|---|
| `packages/alhambra_core` | UI-independent primitives and neutral types |
| `packages/alhambra_profile` | Pure-Dart deployment profile contracts and preflight validation |
| `packages/alhambra_ui` | Design system, widgets, responsive layouts and shells |
| `packages/alhambra_plugin_api`, `alhambra_plugin_runtime`, `alhambra_plugin_host` | Plugin contracts, lifecycle and host composition |
| `packages/alhambra_sdk` | Extension-author API |
| `packages/alhambra_identity*`, `alhambra_workspace`, `alhambra_services`, `alhambra_localization` | Optional shared application infrastructure |
| `packages/alhambra_data*`, `packages/alhambra_network*` | Optional infrastructure adapters |
| `packages/alhambra_commerce_pos_*` | Optional Commerce/POS capability |
| `packages/alhambra_supply_chain_inventory_*` | Optional Supply Chain/Inventory capability |
| `modules/` | Transitional, heterogeneous legacy modules and product/vertical contributions |
| `examples/` | Runnable host and integration examples |
| `alhambra_app/` | Transitional standalone Flutter host and application composition root, not the public package boundary |
| `Docs/` | Architecture, capability contracts, agent guidance, operations and migration evidence |

Before editing, read [the Package & Capability Catalog](Docs/PACKAGE_CAPABILITY_CATALOG.md), search its package and module registries, use [capability discovery](scripts/architecture/discover_capabilities.py) for metadata search and product planning profiles and inspect the [capability relationship graph](Docs/architecture/CAPABILITY_RELATIONSHIPS_M2.json) for providers, consumers, composition, dependencies and host requirements, then inspect the target package manifest, README, public exports, neighboring implementation, tests and consumers. For package-boundary or dependency changes, run `python scripts/architecture/audit_package_dependencies.py`; treat source import findings as lexical evidence, inspect public exports and consumers manually, and do not infer runtime/plugin readiness. Register every new or changed package/module in the appropriate catalog in the same change. A directory name or `pubspec.yaml` alone does not establish ownership or plugin readiness.

## Documentation policy

Documentation follows ownership; do not accumulate architecture, implementation, test procedures or milestone history in this file.

- Keep this root `AGENTS.md` as a concise policy index. Add a rule here only when it is mandatory for nearly every repository task.
- Put detailed agent workflow in `Docs/agent-guidance/`.
- Put cross-cutting technical contracts in `Docs/architecture/`.
- Put durable capability contracts in `Docs/capabilities/<capability>/`.
- Put operational procedures in `Docs/operations/` and historical evidence in `Docs/migrations/<capability>/`.
- Keep module inventory in `modules/README.md`; current module ownership/adoption in its local README; local constraints in the nearest `AGENTS.md`.
- Keep package purpose, public API, installation and package-local examples in each package README.
- Keep root `README.md` a concise project entry point. Do not append capability implementation details, API specifications, milestone reports or runbooks there.
- Do not duplicate a contract across root README, module README, package README and architecture documents. Link to one canonical source.
- Do not bulk-move existing `Docs/*.md` milestone records. Migrate incrementally, update inbound links in the same change and preserve compatibility paths where externally referenced.
- Update `Docs/README.md`, the capability index and local module/package docs when adding or changing durable contracts.

See [documentation structure and ownership](Docs/DOCUMENTATION_STRUCTURE.md) for canonical locations, lifecycle and writing rules. CI checks changed Markdown links, new-document ownership and the root policy-index size budget.

## Change and PR expectations

Every implementation change must:
1. Identify the canonical owner and record a reuse/ownership decision.
2. Preserve dependency direction, optionality, public API and persisted-format compatibility.
3. Include tests at the layer that owns the changed behavior and platform evidence for any platform claims.
4. Run applicable formatter, analyzer, focused tests and architecture checks; report exact commands and outcomes.
5. Update the canonical technical documentation and navigation index when a durable contract changes.
6. Describe migration risks, compatibility behavior and deprecation/removal criteria when replacing existing behavior.

Never report a check as passing unless it actually ran and passed. State environment/SDK limitations explicitly.

## Canonical policy references

- [Agent guidance index](Docs/agent-guidance/README.md)
- [Documentation structure](Docs/DOCUMENTATION_STRUCTURE.md)
- [Capability documentation map](Docs/capabilities/README.md)
- [Package & Capability Catalog](Docs/PACKAGE_CAPABILITY_CATALOG.md) — required discovery and registration index for every package and meaningful module.
- Validate registration with `python scripts/architecture/check_package_catalog.py`; validate relationships with `python scripts/architecture/check_capability_relationships.py`; search reusable owners with `python scripts/architecture/discover_capabilities.py --search <term>`. CI runs the validators and discovery tests.
- [Module inventory](modules/README.md)
- [Neutral foundation consolidation M2 inventory](Docs/architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.md) — current manifest inventory and provisional ownership register; not a substitute for source-level consumer tracing.
- [Contributor workflow](CONTRIBUTING.md)
- Keep `alhambra_data_secure` as a thin optional adapter over the shared `SecureStore` contract; platform policy belongs to the consuming host.
- Follow `Docs/SECURE_STORAGE_CONFIGURATION_POLICY_M10.md` for Android backup exclusions, iOS Keychain accessibility/synchronization, failure handling and plugin-upgrade gates.
- Inject an explicitly configured `FlutterSecureStorage` instance into `FlutterSecureStoreAdapter`; do not silently add app-wide manifest, entitlement, backup or biometric policy inside the adapter.
- Treat secure-store read/decryption errors as failures, not as an empty session. Do not silently reset/delete credentials or enable destructive reset-on-error behavior.
- Revalidate exact upstream API/options and migration behavior against the locked plugin version before upgrades. Never claim backup, device-lock, reinstall, cross-device migration or hardware-backed guarantees without corresponding platform evidence.

## Atomic/composite UI and core/presentation boundaries

- Classify each reusable UI component as atomic, composite or domain/page composition.
- Atomic components implement one visual or interaction responsibility. They receive typed values and caller-owned callbacks; they do not own business rules, persistence, authorization or workflow state.
- Composite components assemble atomic components and neutral layout primitives into a domain-aware reusable pattern. They may render domain read models, but must not duplicate domain policy or own authoritative state transitions.
- Domain/page compositions assemble composites into workflows and responsive screens in an optional capability UI package or application host.
- Keep shared design-system packages domain-neutral. Promote a component there only when multiple independent capabilities need the same semantics and behavior; do not move domain-specific composites into the shared UI package merely because they look reusable.
- Separate pure domain/core logic from UI: core owns values, invariants, policies, lifecycle and ports and must not import Flutter, Riverpod, routing, localization, storage plugins, provider SDKs or UI packages.
- Optional UI packages may depend on core public APIs. Core must never depend on UI. Hosts compose selected core/UI packages and inject state management, routing, localization, responsive layout, authorization and concrete adapters.
- Widgets render state and emit caller-owned intents. They must not execute payment, posting, approval, authorization or persistence operations.
- Keep packages capability-oriented rather than creating one package per widget. Test core policies independently from atomic/composite widget behavior.

