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
| Modules, capability extraction, reuse, consolidation, product composition | [Modules and reuse](Docs/agent-guidance/modules.md) and [modules/AGENTS.md](modules/AGENTS.md) |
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
| `alhambra/` | Transitional standalone host, not the public package boundary |
| `Docs/` | Architecture, capability contracts, agent guidance, operations and migration evidence |

Before editing, inspect the target package manifest, README, public exports, neighboring implementation, tests and consumers. A directory name or `pubspec.yaml` alone does not establish ownership or plugin readiness.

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
- [Module inventory](modules/README.md)
- [Contributor workflow](CONTRIBUTING.md)
