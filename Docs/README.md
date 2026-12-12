# Alhambra Documentation Index

Architecture decisions, public contracts, migration notes and operational guidance
for the Alhambra UI and extension foundation.

Start here:
- [Repository agent instructions](../AGENTS.md)
- [Contributing](../CONTRIBUTING.md)
- [Developer guidelines](DEVELOPER_GUIDELINES.md)
- [Plugin developer guide](PLUGIN_DEVELOPER_GUIDE.md)
- [Plugin-driven navigation M9](PLUGIN_DRIVEN_NAVIGATION_M9.md) — lifecycle-aware navigation contributions, owner-safe groups/items, live registry notifications and host composition guidance.
- [Adaptive plugin navigation presentation M10](ADAPTIVE_PLUGIN_NAVIGATION_PRESENTATION_M10.md) — responsive grouped navigation, stable active destination identity, plugin-removal reconciliation and empty-navigation handling.
- [Repository overview](../README.md)

## Examples
- [Plugin host starter](../examples/plugin_host_starter/README.md) — runnable Flutter host demonstrating plugin activation and contribution registration.
- [Examples index](../examples/README.md) — all maintained examples.

## Architecture and ownership
- [Project portfolio async provider M2.7](PROJECT_PORTFOLIO_ASYNC_PROVIDER_M2_7.md) — adds fail-closed host-injected Riverpod providers for asynchronous portfolio and single-project reads; legacy synchronous screens remain explicitly unmigrated.
- [Hardware module ownership and consolidation M1b](HARDWARE_MODULE_CONSOLIDATION_M1B.md) — traces the duplicated legacy trees, records the existing POS hardware plugin seam, and gates migration on import/route/provider/persistence compatibility evidence.
- [KY Gantt durable command operations M9](GANTT_DURABLE_COMMAND_OPERATIONS_M9.md) — wires date-range edits to host commands with observed revisions, host-supplied idempotency keys, retry reuse, and explicit revision-conflict handling.
- [KY Gantt chart host snapshot M8](GANTT_CHART_HOST_SNAPSHOT_M8.md) — migrates the full chart route to immutable host snapshots, preserves revisions through filtering, and removes local-only schedule edit affordances until durable UI command wiring is complete.
- [KY Gantt dashboard host snapshot M7](GANTT_DASHBOARD_HOST_SNAPSHOT_M7.md) — migrates portfolio dashboard reads to the host-owned immutable schedule snapshot with explicit loading and failure states.
- [KY Gantt legacy mechanism removal M2](GANTT_HOST_DECOUPLING_M2.md) — removes seeded demo data and direct app routing/project/UI/storage dependencies; records the remaining durable schedule integration gate.
- [KY Gantt host command dispatch M6](GANTT_HOST_COMMAND_DISPATCH_M6.md) — centralizes host schedule command execution, preserves caller idempotency keys, and refreshes scoped snapshots after outcomes.
- [KY Gantt host snapshot lifecycle M5](GANTT_HOST_SNAPSHOT_LIFECYCLE_M5.md) — introduces host-scoped immutable async schedule snapshots and preserves opaque task revisions.
- [KY Gantt public API recovery M1](GANTT_PUBLIC_API_M1.md) — restores the missing schedule value types and documents remaining host-only dependency extraction.
- [Project module inventory and plugin boundary M0](PROJECT_MODULE_PLUGIN_INVENTORY_M0.md) — package inventory, legacy app boundary, ownership proposal, duplicate-removal queue and staged migration.
- [Project plugin contracts M1](PROJECT_PLUGIN_CONTRACTS_M1.md) — reuses existing Alhambra plugin contracts, defines project capability IDs, injected ports, package ownership and migration gates.
- [Project domain consolidation M2](PROJECT_DOMAIN_CONSOLIDATION_M2.md) — canonical Project Core primitives and domain ownership decisions.
- [Project legacy model migration audit M2.1](PROJECT_LEGACY_MODEL_MIGRATION_M2_1.md) — verified legacy model overlap, package manifest/public API gaps and safe migration sequence.
- [Project package public API recovery M2.2](PROJECT_PACKAGE_PUBLIC_API_M2_2.md) — replaces generated package barrels with stable, deliberately bounded public APIs and documents remaining legacy migration blockers.
- [Project storage port isolation M2.3](PROJECT_STORAGE_PORT_ISOLATION_M2_3.md) — removes application database coupling and adds tenant/workspace/principal-scoped host persistence ports.
- [Project legacy extraction M2.4](PROJECT_LEGACY_EXTRACTION_M2_4.md) — records the architecture-guard diagnostics, classifies host/UI versus reusable code, and defines the safe portfolio read-path extraction sequence.
- [Project portfolio read boundary M2.5](PROJECT_PORTFOLIO_READ_BOUNDARY_M2_5.md) — adds a Flutter-independent portfolio record and scoped host-injected read port while preserving the legacy UI model and provider.
- [Project portfolio read session M2.6](PROJECT_PORTFOLIO_READ_SESSION_M2_6.md) — adds an async, scope-bound read lifecycle with refresh, stale-response protection and failure-state retention.
- [KY Gantt plugin boundary and consolidation M0](GANTT_PLUGIN_BOUNDARY_M0.md) — verified Gantt package inventory, ownership matrix, coupling/duplication findings and staged plugin extraction gates.

## Documentation conventions

Distinguish implemented behavior from proposals and experimental work. State host
responsibilities, failure semantics, security boundaries and concrete adapter guarantees.
Update this index whenever an architecture or developer document is added.
