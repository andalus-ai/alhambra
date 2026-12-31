# Alhambra Package & Capability Catalog

Status: **canonical discovery and reuse index**  
Repository: `andalus-ai/alhambra`  
Last reviewed: 2026-12-21

## Purpose and authority

This catalog is the required first stop for discovering reusable Alhambra packages, source-only modules, capabilities, adapters, UI contributions, vertical packs, hosts and examples. It establishes where functionality belongs and how it may be composed.

The catalog is an index and ownership contract, not a replacement for package READMEs, capability specifications, API docs, architecture decisions or source-level dependency evidence. Those remain authoritative for their detailed subjects.

**No package or module is considered registered merely because it exists in the tree.** Every tracked Dart/Flutter package manifest must appear in the machine-readable package inventory. Every source-only capability/module family and meaningful module without a manifest must appear in the module catalog. New and existing entries must be kept current in the same change that adds, extracts, renames, deprecates or changes ownership.

## Canonical registry locations

| Registry | Canonical location | What it covers |
|---|---|---|
| Package manifest inventory | [PACKAGE_CAPABILITY_OWNERSHIP_M2.json](architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.json) | Per-`pubspec.yaml` package path, provisional ownership layer, logical owner and disposition. Current baseline: 115 manifests as of 2026-12-21. |
| Package ownership analysis | [PACKAGE_CAPABILITY_OWNERSHIP_M2.md](architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.md) | Inventory methodology, classification meanings, known review questions and source-level closure gates. |
| Source-only and legacy module index | [modules/README.md](../modules/README.md) | Module families and source trees, including entries without their own package manifest. |
| Capability relationship graph | [CAPABILITY_RELATIONSHIPS_M2.json](architecture/CAPABILITY_RELATIONSHIPS_M2.json) | Evidence-backed relationships between packages, capabilities, module families, adapters and hosts. |
| Capability discovery CLI | [discover_capabilities.py](../scripts/architecture/discover_capabilities.py) | Search registered package/module metadata and inspect explicit graph relationships. |
| Product composition profile contract | [PRODUCT_COMPOSITION_PROFILES_M3.json](architecture/PRODUCT_COMPOSITION_PROFILES_M3.json) | Reusable, evidence-backed product composition profiles and explicit unresolved requirements. |
| Capability contract index | [Capabilities](capabilities/README.md) | Durable capability contracts and vertical composition guidance. |
| Package-local adoption contract | Each package's `README.md` and nearest `AGENTS.md` | Public entry points, setup, API ownership, dependencies, usage and local constraints. |
| Repository agent policy | [AGENTS.md](../AGENTS.md), [module guidance](agent-guidance/modules.md), [modules/AGENTS.md](../modules/AGENTS.md) | Mandatory registration, discovery and reuse workflow. |

The JSON inventory is a complete manifest-path register for its stated snapshot, but its ownership labels are provisional. It does not prove source dependency closure, runtime reachability, public API stability, standalone usability or plugin readiness. Do not promote provisional classifications into verified claims without evidence.

## Catalog vocabulary

Every registry entry must use the most accurate classification:

| Kind / layer | Meaning |
|---|---|
| `neutral-foundation` | Minimal, domain-neutral kernel or stable extension contract. |
| `shared-infrastructure` | Optional reusable technical or presentation infrastructure with no business-domain ownership. |
| `shared-infrastructure-adapter` | Optional concrete adapter selected by a host. |
| `framework-infrastructure-review` | Framework API/runtime/host boundary requiring explicit minimality and dependency review. |
| `domain-capability` | Established reusable domain capability with a clear canonical owner. |
| `domain-capability-candidate` | Existing package/module that may own a capability but still needs source/API/consumer validation. |
| `integration-adapter` | Optional integration to a platform, device, provider or external framework. |
| `presentation-contribution` | Reusable UI contribution that consumes host-owned state and commands. |
| `vertical-product-pack` | Composition of capabilities for a business context; it must not fork domain ownership. |
| `legacy-host-application` | Transitional application, shell or global composition root. |
| `example-demo` | Runnable example, showcase, fixture or reference host; never a runtime dependency. |
| `test-support` | Test-only utilities, fixtures or benchmarks. |
| `legacy-or-shared-candidate`, `review-required` | Ownership is unresolved; record the uncertainty and audit gate explicitly. |

Use separate fields for **kind**, **ownership layer**, **lifecycle status** and **confidence**. Do not overload one status string to imply all four.

## Required entry metadata

For each package or independently meaningful module, register and maintain:

- Stable ID and canonical name; exact repository path(s), including package manifest path where applicable.
- Kind/classification, capability family, canonical logical owner and lifecycle status.
- Concise purpose and owned responsibilities; explicit non-goals and duplicate/overlap warnings.
- Public entry points: package import, public barrels, exported contracts, key APIs, extension points and UI contributions.
- Dependencies separated into required, optional, development/test-only and host-injected contracts; identify dependency direction.
- Capabilities provided, consumed and optionally composed; identify compatible vertical/product compositions.
- Required host services/ports and ownership of identity, tenant scope, authorization, routing, persistence, localization and lifecycle.
- Documentation links: local README, local agent instructions, capability contract, architecture/ADR and migration evidence.
- Verification: relevant test commands/suites, platform evidence, CI workflows and known gaps.
- Adoption/readiness: standalone package status, plugin readiness (only when proven), publication/release status and compatibility constraints.
- Evidence date, evidence source and confidence; list unresolved audit questions rather than guessing.

A missing or unverified field must be marked `unknown`, `not-applicable` or `review-required`; never infer it from a folder name or manifest alone.

## Mandatory discovery and reuse workflow

Before implementing any new package, module, widget, service, model, provider, route, adapter, persistence structure or plugin contract:

1. Read this catalog and search both registries for the capability, API, behavior and likely synonyms.
2. Inspect the canonical candidate's local `AGENTS.md`, README, manifest, public barrel, source implementation, tests and consumers.
3. Identify the canonical owner and exact public contract. Reuse through public APIs or narrow host-injected ports; do not import another package's private implementation.
4. Record a reuse decision: existing owner, reused API, composition path, gap not met by configuration/extensions, and why a new owner is necessary if applicable.
5. If ownership is ambiguous or evidence is insufficient, stop and add an audit item instead of creating a parallel implementation.
6. If a new package/module is justified, register it in the appropriate machine-readable and human-readable registry in the same PR, add its local README and nearest agent rules when needed, and link its capability contract.
7. When an existing package/module changes name, path, owner, API, dependency role, lifecycle or adoption status, update the catalog and all affected inbound documentation links in the same PR. Preserve compatibility aliases until removal criteria are met.

A new implementation must not bypass registration by being described as an internal helper, subpackage, plugin, adapter, sample or source-only directory.

## Package vs module registration

- A tracked `pubspec.yaml` is a package entry and must be registered in the package inventory, regardless of whether it lives under `packages/`, `modules/`, `examples/`, `design_system/` or an app directory.
- A source-only module/capability with no manifest must be registered in [modules/README.md](../modules/README.md), with a stable ID, classification, owner, purpose, documentation and explicit manifest status.
- A folder containing multiple packages must register each package separately and may additionally have one family/composition entry.
- A vertical pack, host app, example and adapter must not be mislabeled as a reusable domain capability merely to make it discoverable.
- A package may provide multiple capabilities only when its ownership and API boundary genuinely support that; otherwise record the decomposition/audit question without prematurely splitting it.

## Composition and reuse invariants

- Keep neutral foundation independent of business capabilities. Optional infrastructure and domain capabilities remain opt-in.
- Keep core/domain logic separate from UI and concrete adapters. UI packages may depend on core contracts; core must not depend on Flutter/UI packages.
- Keep package dependency graphs acyclic. Integrate sibling capabilities through stable public contracts, host adapters, events or read models.
- Vertical/product packs compose canonical capabilities; they do not duplicate their aggregates, policies or persistence ownership.
- Home, Admin and Workspace are reusable shells. Dashboard is an optional contribution, not the shell itself.
- Reuse the existing Alhambra plugin API/runtime/host/SDK and contribution registries. Do not introduce a parallel plugin manager or manifest format.
- Numou may be the default downstream service integration in consuming product hosts, but Alhambra remains neutral and accepts alternative host implementations through injectable contracts.
- The existing `packages/alhambra_network` package owns transport-neutral realtime protocol contracts and the separate `alhambra_network_testing.dart` test-support entrypoint. Backend conformance adapters belong in the owning backend's integration-test source set; do not create a second Alhambra package or add a downstream Numou dependency for this test support.
- A directory, manifest, README, demo or successful unit test does not by itself prove plugin readiness, independent releaseability, platform support or production durability.

## Registration change checklist

Every PR that creates or changes a package/module must include a **Catalog and reuse** section:

- [ ] Catalog searched; relevant candidates inspected.
- [ ] Canonical owner and reused public contracts identified.
- [ ] New ownership justified, or existing owner extended.
- [ ] Package manifest inventory updated for every added/removed/renamed manifest.
- [ ] Source-only module index updated where applicable.
- [ ] Local README and nearest `AGENTS.md` updated where needed.
- [ ] Dependencies, composition, host ports and optionality recorded.
- [ ] Maturity, plugin readiness, tests and platform claims backed by evidence.
- [ ] Inbound links and compatibility/migration notes updated.

## Discovery and product composition planning

Use the standard-library discovery CLI from the repository root:

```sh
# Search packages, source-only modules and graph nodes
python scripts/architecture/discover_capabilities.py --search inventory

# Restrict discovery to registered packages or source-only modules
python scripts/architecture/discover_capabilities.py --search payment --kind package
python scripts/architecture/discover_capabilities.py --search finance --kind module

# Inspect documented composition/dependency edges for a graph node
python scripts/architecture/discover_capabilities.py --related-to module:fnb --relation-type composes

# Inspect a product composition planning profile
python scripts/architecture/discover_capabilities.py --profile fnb
python scripts/architecture/discover_capabilities.py --profile pos

# Machine-readable output for agent/tool integration
python scripts/architecture/discover_capabilities.py --search inventory --json
```

The CLI reads the canonical registries directly; it does not maintain a duplicate package list. Search results are candidates for source inspection, not recommendations that a package is production-ready. The graph query reports only explicitly registered edges. An empty result means the relationship is not currently documented in the graph, not that the relationship is impossible or absent in code.

The M3 profile contract records known product composition intents separately from verified dependency edges. Profiles may contain required capabilities, optional integrations, host responsibilities and unresolved evidence gates. A profile is a planning aid, not an install manifest or a guarantee that every capability is currently available.

## Validation and automation

The package and module registries are validated by `python scripts/architecture/check_package_catalog.py`; capability relationship references are validated by `python scripts/architecture/check_capability_relationships.py`. Both run in the [Package and module catalog workflow](../.github/workflows/package-catalog.yml). The validator uses only the Python standard library and checks:



1. Enumerate every `pubspec.yaml` outside generated/build directories and compare exact paths with the package inventory.
2. Fail on unregistered manifests, stale paths, duplicate registrations, malformed ownership metadata or a mismatched declared manifest count.
3. Validate source-only module stable IDs, names, classifications, owners, statuses, documentation fields and path existence against `modules/catalog.json`.
4. Fail when a `source-absent` path reappears without an explicit catalog reconciliation.

The package validator intentionally does not infer ownership from package names, verify Markdown link reachability, inspect source dependency closure or prove plugin readiness. The discovery CLI is covered by standard-library unit tests in `tests/architecture/` and is not a package dependency resolver. The relationship validator checks stable node/edge IDs, allowed relation types, endpoint integrity, evidence paths and referenced repository paths; it does not prove runtime reachability or automatically infer source imports. Continue using the existing source dependency graph and package-boundary scanners for those separate concerns. A passing catalog check proves registration parity and structural metadata only.

## Source-level dependency verification

Use the source audit before changing package dependency declarations or claiming package boundaries:

```sh
python scripts/architecture/audit_package_dependencies.py
python scripts/architecture/audit_package_dependencies.py --json-output /tmp/alhambra-package-dependency-audit.json
```

The audit reuses the existing literal Dart URI scanner and compares imports/exports in package `lib/` and `bin/` production sources against declared runtime dependencies. It reports observed package edges, undeclared production imports, observed import/export cycles and advisory unused-dependency candidates. Test/tool/benchmark imports do not create production dependency findings. The optional `--strict` flag is available for a reviewed migration or local gate; the repository workflow currently runs report mode so pre-existing findings are visible without silently blocking unrelated work.

This is not a Dart AST, analyzer, build graph or runtime call graph. Conditional imports are recorded as alternatives, generated code and builder usage may not be visible, and unused dependencies are advisory. Resolve findings by inspecting manifests, package barrels, generated sources, tests, consumers and host composition. Do not automatically rewrite manifests or infer API ownership from an import edge. Keep the M2 relationship graph evidence-backed and distinct from observed source imports.

## Current repository coverage

- **115 package manifests** are recorded in the M2 machine-readable snapshot (49 under `packages/`, 57 under `modules/`, 7 under `examples/`, 1 app host and 1 design-system showcase).
- The `modules/` source-only and family index covers Commerce, Project, Finance, Mobility, Payment, Dashboard, layout-builder tools, Hardware, Distribution, Farmer, F&B/Coffee, Security, Survey and legacy/shared families. See [module index](../modules/README.md) for current classifications and caveats.
- The package ownership inventory is intentionally provisional; use package source and capability-specific evidence before recommending reuse or migration.

## Related guidance

- [Module and capability catalog](../modules/README.md)
- [Capability documentation map](capabilities/README.md)
- [Reuse and module guidance](agent-guidance/modules.md)
- [Architecture guidance](agent-guidance/architecture.md)
- [Documentation structure](DOCUMENTATION_STRUCTURE.md)
- [Package ownership inventory](architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.md)
