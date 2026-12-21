# Project capability

**Owner:** Project domain and management packages, composed by the host application.

Project is an optional capability family, not a mandatory Alhambra subsystem. Hosts may compose Project Management without Gantt, Dashboard, Finance, Scrumboard, Proposal, Meeting or Construction. Each adjacent capability remains independently selectable.

## Ownership boundaries

- `ky_project_core`: framework-neutral project identifiers, references, lifecycle status, date ranges and host-principal references.
- `ky_project_management`: project portfolio, lifecycle workflows, governance, custom attributes and project-specific policies.
- `ky_project_schedule` (reserved, not yet implemented): generic executable Project schedule aggregate and command/read contracts. Keep it optional and independent from Project Management.
- Project Dashboard: presentation and typed analytics read models; the host analytics capability owns queries, metric definitions and authorization.
- Gantt: schedule visualization and schedule-edit intent; the host selects a generic Project Schedule or vertical-specific schedule source and injects adapters. Gantt owns no authoritative schedule data.
- Construction: construction-specific schedule semantics and commands remain Construction-owned; host adapters expose only supported projections/intents to Gantt.
- Scrumboard: board/sprint interaction and board-specific workflow; it does not become the canonical project-task store.
- Proposal and Meeting: adjacent intake/collaboration capabilities linked through stable references.
- Construction: vertical-specific BOQ, quantity and construction-budget behavior.
- Finance: accounting and posting system of record. Project budget/planning views do not create a second ledger.

Workspace, tenant, identity, authorization, generic files, navigation and plugin lifecycle remain host/platform concerns.

## Architecture and implementation history

### Canonical domain and plugin contracts

- [M0 package inventory and ownership proposal](../../PROJECT_MODULE_PLUGIN_INVENTORY_M0.md)
- [M1 plugin contracts and composition rules](../../PROJECT_PLUGIN_CONTRACTS_M1.md)
- [M2 canonical domain primitives](../../PROJECT_DOMAIN_CONSOLIDATION_M2.md)
- [M2.1 legacy model audit](../../PROJECT_LEGACY_MODEL_MIGRATION_M2_1.md)
- [M2.2 public API recovery](../../PROJECT_PACKAGE_PUBLIC_API_M2_2.md)
- [M2.3 host storage port isolation](../../PROJECT_STORAGE_PORT_ISOLATION_M2_3.md)
- [M2.4 legacy application extraction audit](../../PROJECT_LEGACY_EXTRACTION_M2_4.md)

### Portfolio and analytics

- [M2.5 portfolio read boundary](../../PROJECT_PORTFOLIO_READ_BOUNDARY_M2_5.md)
- [M2.6 portfolio read lifecycle](../../PROJECT_PORTFOLIO_READ_SESSION_M2_6.md)
- [M2.7 async portfolio provider](../../PROJECT_PORTFOLIO_ASYNC_PROVIDER_M2_7.md)
- [M2.8 async portfolio UI](../../PROJECT_PORTFOLIO_READ_UI_M2_8.md)
- [M2.9 atomic host binding](../../PROJECT_ATOMIC_HOST_READ_BINDING_M2_9.md)
- [M2.10 authenticated host-context lifecycle](../../PROJECT_AUTH_CONTEXT_LIFECYCLE_M2_10.md)
- [M5 Project Dashboard Tenun chart migration](../../PROJECT_DASHBOARD_TENUN_M5.md)
- [M6 Visitor Analytics Tenun migration](../../PROJECT_ANALYTICS_TENUN_M6.md)
- [M7 typed analytics read model](../../PROJECT_ANALYTICS_READ_MODEL_M7.md)
- [M8 analytics provider UI](../../PROJECT_ANALYTICS_PROVIDER_UI_M8.md)

### Related capability

- [Gantt capability](../gantt/README.md)

## Composition guidance

Compose only the features the product needs. A project-only product should not acquire Finance or Gantt transitively. A Project + Finance product integrates through Finance-owned query/command contracts. A Project Schedule + Gantt product supplies Gantt's host schedule ports. A Construction + Gantt product supplies a Construction-owned adapter. Products may compose either or both, without making Gantt depend on those implementations. A reporting product may compose the Dashboard with an authorized analytics provider and optional Tenun chart catalog.

Use immutable read models and narrow host-injected ports. Never treat a tenant/workspace/principal scope value as authorization, a visible UI action as permission, or a local in-memory edit as a durable write.

### Persistence adapter

- [M2.26 optional keyset pagination implementation](../../PROJECT_PORTFOLIO_PAGINATION_IMPLEMENTATION_M2_26.md)\n- [M2.27 pagination host-integration audit](../../PROJECT_PORTFOLIO_PAGINATION_HOST_INTEGRATION_AUDIT_M2_27.md)

- [M2.25 filtering and cursor pagination contract](../../PROJECT_PORTFOLIO_PAGINATION_CONTRACT_M2_25.md)

- [M2.24 optional SQLite portfolio adapter](../../PROJECT_SQLITE_QUERY_ADAPTER_M2_24.md)

## Current readiness caveat

The milestone documents record bounded progress, not blanket plugin readiness. Legacy application screens/providers and package dependency gaps remain in parts of the Project tree. Verify each package's public barrel, manifest, tests and host composition independently before calling it independently buildable or distributable.

See [module source catalog](../../../modules/README.md) and [documentation structure](../../DOCUMENTATION_STRUCTURE.md).


## Schedule ownership decision M32

The generic executable Project Schedule domain is reserved for a distinct optional `ky_project_schedule` capability; it is not yet implemented. Project Management remains portfolio/lifecycle/governance, Construction retains vertical schedule semantics, and Gantt remains a host-adapted presentation/intent consumer. See [M32 ownership ADR](../../PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md) and [M33 domain design](../../PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md). The dedicated [Project Schedule capability guide](../project-schedule/README.md) tracks its readiness separately.


## Generic Project Schedule domain design M33

The reserved `ky_project_schedule` capability is designed as a pure-Dart, storage-neutral domain. It owns generic Project schedules, tasks, progress/status and dependency graph invariants; it does not own board columns, time tracking, Construction semantics, persistence or Gantt UI. Multiple dependency edges cannot be losslessly represented by the current Gantt single-predecessor model, so Gantt integration must wait for an additive contract or remain read-only for those edits. See [M33 domain design](../../PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md).


## Source detachment provenance M2.28

The Project package sources were explicitly detached from this repository. Do not recreate them here or assume this repository remains their implementation home. See the [M2.28 provenance audit](../../PROJECT_SOURCE_DETACHMENT_PROVENANCE_M2_28.md) before changing package coordinates or host integration.
