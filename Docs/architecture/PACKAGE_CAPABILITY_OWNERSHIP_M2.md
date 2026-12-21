# Neutral Foundation Consolidation — Repository Inventory M2

Status: **manifest and ownership inventory refreshed; source-level closure remains a separate verification gate** (2026-12-21).

## 1. Purpose

M2 refreshes the repository-wide package inventory against the merged M1 ownership model. It reconciles earlier inventories with the current tree and creates a machine-readable, per-manifest ownership register.

This is not permission to move packages. The register is intentionally provisional: a manifest proves a package boundary exists, not that the package is a plugin, that its declared dependencies match all source imports, or that its public API has no downstream consumers.

## 2. Snapshot and inventory

Source: recursive Git tree for `main`, snapshot date 2026-12-21.

- **115** tracked `pubspec.yaml` manifests.
- **49** manifests under `packages/`.
- **57** manifests under `modules/`.
- **7** runnable/example package manifests under `examples/`.
- **1** application host manifest under `alhambra_app/`.
- **1** design-system showcase manifest under `design_system/`.

The module manifest count is distributed as follows:

| Legacy family | Package manifests | Initial ownership posture |
|---|---:|---|
| Digit | 14 | Digit capability family; separate editor/core/assets/import/export/collaboration boundaries |
| Finance | 12 | Finance capability family; Money, accounting, billing, wallet and persistence require canonical-owner review |
| F&B | 8 | Restaurant, kitchen and production capabilities; compose Commerce and Inventory through contracts |
| Security | 7 | Mixed security capability UI, identity-related features and device integrations; backend authorization remains authoritative |
| Survey | 3 | Survey/question/rating capability candidates; compare overlapping models and persistence |
| Mobility | 2 | Ride capability and passenger application composition; keep product UI separate from reusable ride core |
| Payment | 2 | Payment domain core and UI; payment semantics are not generic infrastructure |
| Tools | 2 | Mixed reusable tools and editor/product functionality; classify per package |
| Commerce, Common, CRM, Dashboard, Education, Gallery, Hardware | 1 each | Mixed legacy package families; do not infer ownership from family name alone |

The full list of 115 manifest paths and provisional ownership labels is in [PACKAGE_CAPABILITY_OWNERSHIP_M2.json](PACKAGE_CAPABILITY_OWNERSHIP_M2.json).

## 3. Reconciliation with existing repository evidence

M2 does not replace or duplicate existing audits. It treats them as specialized evidence sources:

- [Module Inventory and Dependency Audit M1](../MODULE_INVENTORY_DEPENDENCY_AUDIT_M1.md) records the earlier legacy-module inventory, exact Git-blob duplicate candidates and migration cautions. Its historical counts are not the current manifest snapshot.
- [Source Dependency Graph Automation M1a](../SOURCE_DEPENDENCY_GRAPH_M1A.md) documents the checkout-backed scanner for manifests, dependency edges, imports/exports/parts, route/provider hints and exact-content groups.
- [Dart package boundary scanner M24/M25](DART_PACKAGE_BOUNDARY_SCANNER_M24.md) and [M25](DART_PACKAGE_BOUNDARY_SCANNER_M25.md) record lexer correctness fixes; the scanner remains lexical, not a full Dart AST or runtime reachability proof.
- Capability-specific audits under `Docs/architecture/` and `Docs/capabilities/` remain authoritative for their narrower domains, including Commerce/POS, Finance, F&B, Gantt, Hardware, Localization and Supply Chain/Inventory.

Do not create a second source scanner or a second plugin registry. Extend the existing scanner only when it cannot emit a required field, with deterministic fixtures and tests.

## 4. Ownership inventory and provisional disposition

The machine-readable register uses these classifications:

| Classification | Meaning | Required treatment |
|---|---|---|
| `neutral-foundation` | Minimal kernel or stable extension contract | Keep business meaning, storage engines, network clients and product UI out |
| `framework-infrastructure-review` | Framework API/runtime/host surface whose minimality and dependency direction need review | Split contract from optional host implementation only when evidence supports it |
| `shared-infrastructure` | Optional domain-neutral technical/presentation contracts | Keep adapters optional; verify no domain policy or mandatory identity dependency |
| `shared-infrastructure-adapter` | Concrete optional adapter for storage, lifecycle, plugin installation, provenance or revocation | Host-selected; never silently included in every app |
| `domain-capability` | Explicit Commerce/POS or Inventory capability package | Keep its domain contracts and workflows owned by that capability |
| `domain-capability-candidate` | Package under a legacy business family | Audit core/application/adapter/UI boundaries before extraction |
| `legacy-or-shared-candidate` | Mixed legacy tree whose folder name is not sufficient evidence | Decide per package and per symbol; do not move the entire family |
| `integration-adapter` | Optional connector to an external framework/provider | Keep external runtime optional and behind a host-selected adapter |
| `test-support` | Test or benchmark-only package | Must not be a runtime dependency |
| `review-required` / `capability-or-integration-review` | Ambiguous ownership or broad surface | Trace public API, imports and consumers before classifying |

The classifications are a triage index, not a final architecture verdict. In particular, `alhambra_api`, plugin runtime/host, identity/workspace/services, intelligence, and mixed legacy families need source-level review rather than automatic moves.

## 5. Early dependency and boundary questions

The sampled manifests show useful seams and a few areas that deserve explicit graph review:

1. `alhambra_core` is a small pure-Dart package with only `meta` as a runtime dependency. Preserve this minimal shape.
2. `alhambra_data` and `alhambra_network` expose separate contracts, with concrete SQLite, Sembast, SharedPreferences, secure-storage and Dio adapters declared in separate packages. Preserve adapter optionality.
3. `alhambra_api` currently declares dependencies on identity, workspace, intelligence and networking. Determine whether it is a broad application-facing facade or whether its contracts should be decomposed into narrower API packages; do not call this a defect until source exports and consumers are traced.
4. `alhambra_services` and `alhambra_workspace` declare identity dependencies. Verify whether they truly require identity types or should accept host-injected neutral principals/context ports.
5. `alhambra_commerce_pos_sembast` declares a dependency on POS bootstrap as well as POS storage. Review whether the adapter is depending on a composition package in the wrong direction; inspect source imports and actual public contract ownership before changing it.
6. `alhambra_supply_chain_inventory_sqlite` declares domain/application contracts and a data contract, while the concrete SQLite adapter is dev-only. Verify this is an intentional host-injected database boundary.
7. `alhambra_plugin_project` points from the plugin adapter to the legacy Project Management package. Keep this as an explicit integration seam until the Project capability has a stable package API and consumer migration plan.

These are targeted review questions based on manifest declarations, not confirmed dependency violations.

## 6. Required source-level closure

Use the existing scanner and manual tracing to complete the next inventory layer:

- Run `python3 scripts/architecture/source_dependency_graph.py --json-output build/architecture/source-dependency-graph.json --markdown-output build/architecture/source-dependency-graph.md`.
- Run `python3 -m unittest discover -s scripts/architecture -p 'test_*.py'`.
- Run the package-boundary checks and inspect unresolved/missing edges.
- For each package, capture declared dependencies, actual import/export/part edges, public barrels, downstream consumers, routes/deep links, provider registrations, generated sources, serialization keys and persisted schema ownership.
- Separate runtime dependencies from dev/test dependencies and path dependencies from external packages.
- Distinguish exact duplicate bytes from semantic duplication and intentional compatibility facades.
- Record owner, consumers, replacement, compatibility path and removal gate before any source move.

The current milestone does not claim those commands ran in this environment. The machine-readable file is a manifest-path ownership register, not a fabricated scanner result.

## 7. Consolidation priorities

| Priority | Area | Decision gate |
|---|---|---|
| P0 | Framework kernel, plugin API/runtime/host and UI | Demonstrate a minimal host without any business capability or optional adapter |
| P1 | Shared infrastructure dependency direction | Remove accidental mandatory dependencies; preserve host injection and adapter optionality |
| P2 | Commerce/POS and Supply Chain/Inventory | Validate the existing capability contracts and ensure neither pulls in the other by default |
| P3 | Finance, F&B, Project, Mobility, Digit and Payment | Reuse capability-specific audits; identify canonical domain owners and separate core/UI/adapters |
| P4 | Legacy Common, Tools, Dashboard, Hardware, Gallery and Security trees | Classify per package; preserve forwarding exports and app behavior during extraction |
| P5 | Product/application composition | Prove independent Commerce-only, POS-only, Project-only and Project+Finance compositions |

No bulk package moves, renames or deletions are included in M2.

## 8. Acceptance criteria

- The inventory accounts for every tracked `pubspec.yaml` in the snapshot.
- Every manifest has a provisional ownership classification and an explicit confidence caveat.
- Existing source-scanner and capability audits are reused rather than duplicated.
- Manifest-declared dependency questions are distinguished from confirmed source-level violations.
- No package is called plugin-ready solely because it has a manifest or is located under `packages/`.
- No source move or deletion occurs without public API, consumer, route, provider, generated-code and persistence evidence.
- Follow-up work is scoped to bounded dependency repairs or capability consolidation with compatibility tests.
