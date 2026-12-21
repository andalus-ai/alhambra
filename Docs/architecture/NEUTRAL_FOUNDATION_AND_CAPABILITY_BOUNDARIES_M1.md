# Neutral Foundation, Shared Infrastructure and Capability Boundaries — M1

Status: architecture consolidation baseline and migration contract.
Scope: classify the current repository without moving packages or changing public APIs.
Evidence: current `main` package tree, selected package manifests, repository README,
root AGENTS.md, module catalog and existing architecture documents.
This document is a classification baseline, not a completed dependency-graph audit.

## 1. Decision

Alhambra is a neutral, reusable application framework foundation. It is not a
Commerce, ERP, Finance, F&B or Supply Chain framework.

The repository must distinguish four ownership levels:

1. **Neutral foundation** — the smallest framework kernel and stable extension
   contracts. It contains no business-domain vocabulary or business workflows.
2. **Shared infrastructure** — optional, reusable technical services and
   adapters that can support multiple unrelated capabilities. It remains
   domain-neutral and is never mandatory merely because a capability exists.
3. **Domain capabilities** — independently selectable business capabilities.
   Each capability owns its domain model and business rules, application
   use-cases, optional infrastructure adapters and optional presentation
   contributions. A capability may contain several cohesive sub-capabilities.
4. **Products and applications** — deployable compositions that select
   capabilities, layouts, integrations, profiles and product-specific workflows.
   Product composition is not part of the neutral foundation.

A **domain** is an ownership boundary for business meaning and invariants.
A **capability** is an independently selectable unit of business functionality.
A capability can span domain, application, adapter and presentation packages;
these are not competing classifications.

## 2. Dependency direction

```text
Product application / host
  ├── selects domain capabilities
  ├── selects shared infrastructure adapters
  ├── selects integrations
  └── owns routes, product policy and composition
            │
            ▼
Domain capability packages
  ├── domain contracts and rules
  ├── application use-cases
  ├── optional infrastructure adapters
  └── optional presentation contributions
            │
            ▼
Optional shared infrastructure
  ├── persistence / networking / identity adapters
  ├── localization / device / observability services
  └── plugin and application lifecycle infrastructure
            │
            ▼
Neutral foundation
  ├── minimal types and contracts
  ├── extension points
  └── stable framework primitives
```

This is an ownership/dependency guide, not a requirement that every capability
depend on every layer. A domain package should depend only on the smallest
neutral contracts it needs. An infrastructure adapter implements a port; it
must not become the owner of the business model. Product hosts are composition
roots and may depend on all selected layers.

Forbidden directions:

- Neutral foundation -> shared infrastructure implementation.
- Neutral foundation or shared infrastructure -> Commerce, Supply Chain,
  Finance, F&B, Project or another business domain.
- One capability -> another capability's private implementation or storage.
- Domain -> Flutter presentation, database engine, HTTP client or product host.
- Generic bootstrap/loader -> a default bundle of business capabilities.
- Capability -> product application or product-specific route/provider state.

Cross-capability collaboration must use explicit public contracts, events or
host-owned integration adapters. Avoid peer capability dependency cycles.

## 3. Repository classification (logical ownership)

The existing flat `packages/` layout is retained during this migration. The
following classification is provisional until every manifest, import, public
export and consumer has been audited.

### 3.1 Neutral foundation

| Existing package | Intended responsibility |
|---|---|
| `alhambra_core` | UI-independent primitives and neutral types |
| `alhambra_api` | Public framework-level contracts; verify exact scope before expanding |
| `alhambra_plugin_api` | Plugin and contribution contracts |
| `alhambra_plugin_runtime` | Compiled plugin registration and lifecycle |
| `alhambra_sdk` | Extension-author API |

Keep this layer small. Do not place business entities, business workflows,
storage providers, networking clients or product-specific UI here.

### 3.2 Shared application and technical infrastructure

These packages are optional and must be independently selectable. Their
presence in this list does not imply that all applications need them.

| Package family | Intended responsibility |
|---|---|
| `alhambra_ui` | Design system, reusable widgets, responsive layouts and generic shells |
| `alhambra_profile` | Deployment profile contracts and capability preflight; no secret or authorization ownership |
| `alhambra_plugin_host`, `alhambra_plugin_host_services` | Optional host lifecycle composition and host service ports |
| `alhambra_data`, `alhambra_data_*` | Persistence contracts and concrete storage adapters |
| `alhambra_network`, `alhambra_network_*` | Networking contracts and transport adapters |
| `alhambra_identity`, `alhambra_identity_*` | Optional identity integration and provider adapters; backend remains authoritative |
| `alhambra_localization` | Shared localization infrastructure and locale resolution |
| `alhambra_workspace` | Generic workspace context/services, not a product workspace |
| `alhambra_services` | Shared service contracts/utilities; audit for domain leakage |
| `alhambra_lifecycle_*` | Lifecycle persistence adapters and test/benchmark support |
| `alhambra_plugin_install_*`, `alhambra_plugin_provenance_*`, `alhambra_plugin_revocation_*` | Optional plugin installation metadata, provenance and revocation adapters |
| `alhambra_plugin_test`, `alhambra_project_test` | Test support; not runtime dependencies |
| `alhambra_charts_tenun` | Optional chart presentation adapter over Tenun |
| `alhambra_adapter_batik` | Optional rendering/format adapter; verify exact owner and consumers |
| `alhambra_intelligence` | Optional integration surface; keep model/provider implementations outside core |

Do not make these packages mandatory as a group. In particular, rendering
Alhambra UI must not require identity, workspace, persistence, networking,
analytics, intelligence or any business capability.

### 3.3 Domain capabilities

Business-specific packages remain optional capability packages, even when
their names use the `alhambra_*` prefix.

| Capability | Current package family | Ownership rule |
|---|---|---|
| Commerce / POS | `alhambra_commerce_pos_*` | POS payload, outbox, crypto, storage and bootstrap contracts belong to the POS capability, not shared infrastructure |
| Supply Chain / Inventory | `alhambra_supply_chain_inventory_*` | Inventory lots, reservations, stock movements and inventory persistence belong to Inventory |
| Project / Scheduling | `modules/project/*`, related project packages | Project portfolio and schedule semantics stay in their owning capability; shared Gantt UI must not own domain state |
| Finance | `modules/finance/*` | Money/accounting/billing/reporting ownership must be explicitly separated and reused by consumers |
| F&B | `modules/fnb/*` | Restaurant, kitchen and production capabilities compose Commerce/Inventory through contracts; do not fork them |
| CRM, Workforce, Survey, Education, Tools, Digit and other module families | `modules/*` | Treat as capability candidates or legacy capability groups; audit before declaring extraction complete |

#### Commerce POS package disposition

- `alhambra_commerce_pos_domain`: Commerce/POS domain contract package.
- `alhambra_commerce_pos_storage` and `alhambra_commerce_pos_sembast`:
  capability-owned storage ports/adapter implementation, subject to dependency
  and durability verification.
- `alhambra_commerce_pos_crypto`: capability-owned crypto integration boundary
  unless a proven identical neutral cryptographic contract is extracted.
- `alhambra_commerce_pos_bootstrap`: POS-specific bootstrap/recovery
  composition; it must not be a generic Alhambra bootstrap or load unrelated
  capabilities.

#### Supply Chain Inventory package disposition

- `alhambra_supply_chain_inventory_domain`: pure Inventory domain contracts.
- `alhambra_supply_chain_inventory_application`: Inventory use-cases and
  orchestration over injected ports.
- `alhambra_supply_chain_inventory_sqlite`: optional Inventory persistence
  adapter.
- Inventory can be consumed by retail, F&B, manufacturing or warehouse
  applications without making those products part of the Inventory package.

### 3.4 Product and application compositions

| Existing location | Classification |
|---|---|
| `alhambra/` | Transitional standalone application/host; not a reusable foundation package |
| `examples/` | Demonstration hosts and composition examples |
| Product-specific bootstrap packages | Application composition helpers for one explicitly named product/capability set |
| Future retail, restaurant, warehouse, ERP or project-finance applications | Product compositions that select capabilities; not framework foundations |

A product may use a profile such as demo or production, but a profile is
configuration/composition policy, not a business capability and not a security
grant.

## 4. Shared infrastructure versus domain ownership

A package belongs in shared infrastructure only when its primary concepts are
technical and reusable across unrelated domains without importing their models.

Examples:

- A generic key-value store contract is shared infrastructure.
- Inventory stock-on-hand and reservation policies are Inventory domain.
- A generic HTTP transport is shared infrastructure.
- Checkout, payment authorization and order lifecycle are Commerce domain.
- A generic localization resolver is shared infrastructure.
- Product-specific translation keys and labels are owned by their capability.
- A generic file/blob storage port may be shared infrastructure.
- Lot traceability, expiry, stock valuation and warehouse allocation are
  domain-owned behavior.
- A generic chart renderer is shared presentation infrastructure.
- A revenue recognition chart or inventory turnover metric is capability-owned
  semantics, even if it uses the shared chart renderer.

Do not extract a business concept into shared infrastructure merely because
multiple packages currently use it. First identify its canonical domain owner
and expose a stable contract or read model for other capabilities.

## 5. Naming and physical organization

Keep existing package paths stable in M1. Logical ownership is more important
than immediately moving directories, and mass moves can break Dart imports,
workspace configuration, CI paths, generated files and downstream consumers.

For new packages, use names that reveal the owner and layer:

- Neutral: `alhambra_core`, `alhambra_plugin_api`.
- Shared infrastructure: `alhambra_data_sqlite`,
  `alhambra_network_dio`.
- Capability: `alhambra_<capability>_<subcapability>_<layer>`, where useful.
- Product composition: `<product>_application` or
  `alhambra_<product>_<scenario>_bootstrap` only when it truly is a reusable
  product bootstrap.

Avoid generic names such as `alhambra_common`, `alhambra_business` or
`alhambra_shared` for mixed domain logic. A shared package needs a named owner,
a narrow contract and documented consumers.

Possible future physical grouping (not an immediate move plan):

```text
packages/
  foundation/
  infrastructure/
  capabilities/
    commerce/
    supply_chain/
    finance/
    project/
    fnb/
  integrations/
  application_support/
examples/
applications/
```

Do not introduce wrapper packages solely to mirror these folders. Use Dart
workspace/package boundaries where they provide independent API, dependency,
testing or release value.

## 6. Rules for capability composition

- A host selects only the capability packages it intends to ship.
- A capability can be used without its default presentation contribution.
- A capability's UI can be hosted in different shells and layouts.
- Capabilities may depend on neutral foundation and selected shared
  infrastructure contracts; they must not require all adapters.
- A product pack composes capabilities but does not duplicate their entities,
  policies, persistence or use-cases.
- Hardware and device adapters are optional and must not be pulled in by a
  non-hardware application profile.
- Numou and other backend integrations remain optional integrations. A local,
  demo or alternative backend composition must remain possible where supported.
- Mobile is the first-class delivery target, followed by desktop and web, with
  platform-specific adapters selected explicitly.

## 7. Migration sequence and safety gates

| Milestone | Scope | Required evidence |
|---|---|---|
| M1 — this document | Establish ownership taxonomy and rules | Architecture review; no source moves |
| M2 | Inventory every package/module manifest, public export, import and consumer | Reproducible package/dependency inventory |
| M3 | Identify domain leakage and duplicate ownership | Evidence-backed owner/disposition matrix |
| M4 | Consolidate shared infrastructure contracts | Acyclic dependency graph and adapter conformance tests |
| M5 | Consolidate capability package boundaries, starting with POS and Inventory | Public API/consumer audit and compatibility tests |
| M6 | Normalize application/bootstrap composition | Minimal standalone hosts for independent capability sets |
| M7 | Optional physical directory grouping and legacy retirement | Import migration, CI, persistence and release evidence |

Before moving or deleting code, trace relative imports, package exports,
workspace manifests, generated code, routes, providers, persisted settings,
serialized formats, migrations and all downstream consumers. Preserve
forwarding exports where needed. Do not claim a migration is complete based
only on directory structure or unit tests.

## 8. Acceptance criteria

- A minimal Alhambra host can compile without Commerce, Supply Chain, Finance,
  F&B, Project or any other business capability.
- A Commerce/POS host does not pull in Inventory unless explicitly composed.
- An Inventory host does not pull in POS or Commerce application workflows.
- A Project-only or Finance-only host does not inherit unrelated capabilities.
- Shared infrastructure packages contain no business aggregates or policies.
- Each business concept has one canonical domain owner.
- Product applications are composition roots, not dependency owners for
  reusable capabilities.
- Optional capability removal does not break unrelated features.
- Package dependency graphs remain acyclic and are checked in CI.
- All changes preserve public API and persisted-data compatibility until
  explicit migration evidence permits retirement.

## 9. Explicit non-goals for M1

- No package or directory moves.
- No renaming of existing packages.
- No deletion of legacy modules.
- No new business-domain abstraction or duplicate shared model.
- No claim that every current package has passed a complete source-level audit.
- No claim that package extraction, production durability or platform support
  is validated merely because this architecture document exists.
