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
- [Runtime-driven plugin navigation and view integration M11](PLUGIN_RUNTIME_NAVIGATION_VIEW_INTEGRATION_M11.md) — host-side projection from lifecycle-aware runtime contributions to Home/Admin/Workspace shell navigation, live view resolution and safe deactivation fallback.
- [Repository overview](../README.md)

## Examples
- [Plugin host starter](../examples/plugin_host_starter/README.md) — runnable Flutter host demonstrating plugin activation and contribution registration.
- [Examples index](../examples/README.md) — all maintained examples.

## Architecture and ownership
- [Finance module inventory and consolidation M0](FINANCE_MODULE_CONSOLIDATION_M0.md) — inventories legacy finance families, records ownership/duplicate evidence, and defines safe accounting-core and plugin-consolidation milestones.
- [Commerce POS host-owned outbox persistence M14](COMMERCE_POS_HOST_OWNED_OUTBOX_PERSISTENCE_M14.md) — removes the undeclared LocalDB dependency from the POS outbox and requires a durable host-injected persistence adapter.
- [KY Gantt inspector command factories M10](GANTT_INSPECTOR_COMMAND_FACTORIES_M10.md) — validates revision-safe inspector updates, create/delete intents, progress/date constraints, and dependency integrity without prematurely enabling local-only UI writes.
- [Hardware module ownership and consolidation M1b](HARDWARE_MODULE_CONSOLIDATION_M1B.md) — traces the duplicated legacy trees, records the existing POS hardware plugin seam, and gates migration on import/route/provider/persistence compatibility evidence.
- [Hardware module ownership and consolidation M1b](HARDWARE_MODULE_CONSOLIDATION_M1B.md)
- [Hardware source trace M1c](HARDWARE_SOURCE_TRACE_M1C.md) — inventories both hardware source trees, records the 25 paired paths and makes the pending full graph/consumer-trace evidence boundary explicit. — traces the duplicated legacy trees, records the existing POS hardware plugin seam, and gates migration on import/route/provider/persistence compatibility evidence.
- [KY Gantt durable command operations M9](GANTT_DURABLE_COMMAND_OPERATIONS_M9.md) — wires date-range edits to host commands with observed revisions, host-supplied idempotency keys, retry reuse, and explicit revision-conflict handling.
- [KY Gantt chart host snapshot M8](GANTT_CHART_HOST_SNAPSHOT_M8.md) — migrates the full chart route to immutable host snapshots, preserves revisions through filtering, and removes local-only schedule edit affordances until durable UI command wiring is complete.
- [KY Gantt dashboard host snapshot M7](GANTT_DASHBOARD_HOST_SNAPSHOT_M7.md) — migrates portfolio dashboard reads to the host-owned immutable schedule snapshot with explicit loading and failure states.
- [KY Gantt legacy mechanism removal M2](GANTT_HOST_DECOUPLING_M2.md) — removes seeded demo data and direct app routing/project/UI/storage dependencies; records the remaining durable schedule integration gate.
- [KY Gantt host command dispatch M6](GANTT_HOST_COMMAND_DISPATCH_M6.md) — centralizes host schedule command execution, preserves caller idempotency keys, and refreshes scoped snapshots after outcomes.
- [KY Gantt host snapshot lifecycle M5](GANTT_HOST_SNAPSHOT_LIFECYCLE_M5.md) — introduces host-scoped immutable async schedule snapshots and preserves opaque task revisions.
- [KY Gantt public API recovery M1](GANTT_PUBLIC_API_M1.md) — restores the missing schedule value types and documents remaining host-only dependency extraction.
- [Project module inventory and plugin boundary M0](PROJECT_MODULE_PLUGIN_INVENTORY_M0.md) — package inventory, legacy app boundary, ownership proposal, duplicate-audit queue and staged migration.
- [Project plugin contracts M1](PROJECT_PLUGIN_CONTRACTS_M1.md) — reuses existing Alhambra plugin contracts, defines project capability IDs, injected ports, package ownership and migration gates.
- [Project domain consolidation M2](PROJECT_DOMAIN_CONSOLIDATION_M2.md) — canonical Project Core primitives and domain ownership decisions.
- [Project legacy model migration audit M2.1](PROJECT_LEGACY_MODEL_MIGRATION_M2_1.md) — verified legacy model overlap, package manifest/public API gaps and safe migration sequence.
- [Project package public API recovery M2.2](PROJECT_PACKAGE_PUBLIC_API_M2_2.md) — replaces generated package barrels with stable, deliberately bounded public APIs and documents remaining legacy migration blockers.
- [Project storage port isolation M2.3](PROJECT_STORAGE_PORT_ISOLATION_M2_3.md) — removes application database coupling and adds tenant/workspace/principal-scoped host persistence ports.
- [Project portfolio read boundary M2.5](PROJECT_PORTFOLIO_READ_BOUNDARY_M2_5.md) — adds a Flutter-independent portfolio record and scoped host-injected read port while preserving the legacy UI model and provider.
- [Project portfolio read session M2.6](PROJECT_PORTFOLIO_READ_SESSION_M2_6.md) — adds an async, scope-bound read lifecycle with refresh, stale-response protection and failure-state retention.
- [Project portfolio async provider M2.7](PROJECT_PORTFOLIO_ASYNC_PROVIDER_M2_7.md) — adds fail-closed host-injected Riverpod providers for asynchronous portfolio and single-project reads; legacy synchronous screens remain explicitly unmigrated.
- [Project legacy application extraction M2.4](PROJECT_LEGACY_EXTRACTION_M2_4.md) — records the failing guard's 134-file Project Management diagnostic set, classifies host/UI versus reusable code, and defines the safe portfolio read-path extraction sequence.
- [Project module inventory and plugin boundary M0](PROJECT_MODULE_PLUGIN_INVENTORY_M0.md) — package inventory, legacy app boundary, ownership proposal, duplicate-audit queue and staged plugin migration.
- [KY Gantt plugin boundary and consolidation M0](GANTT_PLUGIN_BOUNDARY_M0.md) — verified Gantt package inventory, ownership matrix, coupling/duplication findings and staged plugin extraction gates.
- [Component module consolidation baseline](COMPONENT_MODULE_CONSOLIDATION.md) — inventory of imported component groups, duplicate ownership candidates, plugin boundaries and staged migration.
- [Legacy component plugin migration M1](COMPONENT_PLUGIN_MIGRATION_M1.md) — applies the existing Alhambra plugin pattern to the imported component tree and defines package, ownership, duplicate-removal and validation gates.
- [Reusable dashboard presentation primitives M9](REUSABLE_DASHBOARD_PRESENTATION_M9.md) — adds neutral metric cards/grids and section composition to alhambra_ui, reusing shared async states.
- [Project Analytics provider UI M8](PROJECT_ANALYTICS_PROVIDER_UI_M8.md) — binds the typed host provider to visitor analytics with real metrics, top pages, device shares and timezone-aware date-range selection.
- [Project Analytics read model contract M7](PROJECT_ANALYTICS_READ_MODEL_M7.md) — typed analytics query, metric, page and device-share contracts with host-owned authorization.
- [Project Analytics Tenun migration M6](PROJECT_ANALYTICS_TENUN_M6.md) — removes the remaining sample-driven Visitor Analytics screen and routes analytics charts through the host-provided Tenun catalog.
- [Project Dashboard Tenun migration M5](PROJECT_DASHBOARD_TENUN_M5.md) — migrates the Performance Overview charts to the host-provided Tenun catalog and records the remaining Visitor Analytics consumer.
- [Legacy dashboard chart migration M4](LEGACY_DASHBOARD_CHART_MIGRATION_M4.md) — strict conversion of the supported legacy GChart data subset to native Tenun JSON; rejects unsupported options instead of losing behavior.
- [Tenun dashboard composition M3](TENUN_DASHBOARD_COMPOSITION_M3.md) — responsive host-composed dashboard chart grid, shared catalog port, and incremental migration policy for legacy dashboard charts.
- [Tenun chart integration M2](TENUN_CHART_INTEGRATION_M2.md) — makes Tenun the chart engine and defines the optional Alhambra plugin adapter, host data port, global registry lifecycle, and Pro/3D opt-in boundaries.
- [Commerce POS legacy audit and hardware boundary M9](COMMERCE_POS_LEGACY_AUDIT_M9.md) — consolidates POS data-contract ownership, records legacy hardware and outbox risks, and introduces optional vendor-neutral host ports.
- [Commerce POS outbox corruption safety M11](COMMERCE_POS_OUTBOX_CORRUPTION_SAFETY_M11.md) — fails closed on corrupt or incompatible offline-order snapshots, preserves the original data, and defines the host recovery and encryption migration gates.
- [Commerce POS secure key injection M12](COMMERCE_POS_SECURE_KEY_INJECTION_M12.md) — introduces a host-overridable asynchronous encryption-key provider while preserving the legacy database key until a verified re-key migration is available.
- [Commerce POS LocalDB migration readiness M13](COMMERCE_POS_LOCALDB_MIGRATION_READINESS_M13.md) — records the missing LocalDB dependency/runtime evidence and defines the non-destructive prerequisites for key rotation and recovery.
- [Commerce Catalog duplicate consolidation M10](COMMERCE_CATALOG_DUPLICATE_CONSOLIDATION_M10.md) — keeps one canonical legacy Catalog provider implementation while preserving the former import path as a deprecated forwarding export.
- [Commerce POS plugin boundary M8](COMMERCE_POS_PLUGIN_M8.md) — host-composed POS terminal shell, capability ownership and the legacy migration gate.
- [Commerce plugin boundaries](COMMERCE_PLUGIN_BOUNDARIES.md) — commerce capability ownership, plugin composition rules, duplicate inventory and staged consolidation plan.
- [Commerce plugin contracts M2](COMMERCE_PLUGIN_CONTRACTS_M2.md) — compiled Catalog plugin contract, stable IDs and host-injected read port.
- [Commerce Catalog host integration M3](COMMERCE_PLUGIN_HOST_INTEGRATION_M3.md) — bounded host query adapter, runtime activation tests and lifecycle behavior.
- [Commerce Catalog legacy integration M4](COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md) — Product/Catalog service audit, trusted-scope requirements and the explicit gate before legacy provider migration.
- [Commerce Ordering plugin M5](COMMERCE_ORDERING_PLUGIN_M5.md) — host-composed Cart, Checkout and Order ports, explicit Payment authorization and Fulfillment quote flow.
- [Commerce Ordering host integration M6](COMMERCE_ORDERING_HOST_INTEGRATION_M6.md) — audited legacy provider behavior, consolidated the duplicate Checkout import path, and records the tenant-scoped host-service gate before route migration.
- [Commerce Checkout expiry guard M7](COMMERCE_CHECKOUT_EXPIRY_GUARD_M7.md) — blocks order submission from an expired fulfillment quote in the UI and documents mandatory server-side validation.
- [Package architecture guardrails](PACKAGE_ARCHITECTURE_GUARDRAILS.md) — manifest and source dependency validation, cycle detection and neutral UI boundaries.
- [Foundation architecture baseline](FOUNDATION_ARCHITECTURE_BASELINE.md) — verified package inventory, ownership rules, dependency boundaries, API maturity and compatibility policy.
- [Package API and compatibility governance](PACKAGE_API_COMPATIBILITY_GOVERNANCE.md) — public API maturity, SemVer, deprecation windows, package-level Dart/Flutter compatibility evidence and release review checklist.
- [Identity authorization security contract](IDENTITY_AUTHORIZATION_SECURITY.md) — fail-closed behavior, principal trust boundaries, audit sink semantics and production limitations.
- [Identity SQLite adapters](../packages/alhambra_identity_sqlite/README.md) — durable single-host membership, role, and authorization-audit persistence.
- [Jezaku host integration contract](JEZAKU_HOST_INTEGRATION_CONTRACT.md) — consumer responsibilities, dependency pinning, backend authority, plugin execution boundary and adoption gates.
- [UI package boundaries](ALHAMBRA_UI_PACKAGE_BOUNDARIES.md) — dependency direction and presentation-only rules.
- [Application host composition](APPLICATION_HOST_COMPOSITION.md) — product ownership, profiles, layout selection and composition roots.
- [Reusable Home and Admin shell composition M4](REUSABLE_HOME_ADMIN_SHELL_COMPOSITION_M4.md) — shell-independent modules, distinct Home/Admin experiences, shared layouts, authorization boundaries and staged implementation milestones.
- [Home experience implementation M5](HOME_EXPERIENCE_M5.md) — reusable HomeShell API, host-composed content slots, adaptive layouts, ownership and security boundaries.
- [Admin experience implementation M6](ADMIN_EXPERIENCE_M6.md) — reusable AdminShell API, organization/identity/module/audit/operations slots, responsive layouts and authorization boundaries.
- [Plugin shell-region activation and host composition M7](PLUGIN_SHELL_REGION_ACTIVATION_M7.md) — exposes plugin-owned shell-region registration through PluginContext, validates host regions, and verifies lifecycle cleanup.
- [Home and Admin plugin host composition M8](HOME_ADMIN_PLUGIN_HOST_COMPOSITION_M8.md) — demonstrates one runtime-activated feature view rendered in both HomeShell and AdminShell, with host-level integration tests.
- [Explicit plugin bundle composition](PLUGIN_BUNDLE_COMPOSITION.md) — compiled host-supplied bundles and activation failures.
- [Layout plugin extensibility](LAYOUT_PLUGIN_EXTENSIBILITY.md) — layout extension contracts and compatibility.

## Installation and recovery
- [Transactional installation crash-recovery conformance](INSTALLATION_CRASH_RECOVERY_CONFORMANCE.md) — durable worker fencing, interruption handling, operator-controlled reconciliation and bounded audit inspection.
- [Installation audit operations and maintenance](INSTALLATION_AUDIT_OPERATIONS_AND_MAINTENANCE.md) — health inspection, passive WAL checkpointing, backup/restore coordination and operational signals.
- [Installation backup verification and disaster recovery](INSTALLATION_BACKUP_VERIFICATION_AND_DISASTER_RECOVERY.md) — coordinated backup manifests, artifact verification, isolated restore drills and RPO/RTO evidence.

## Plugin contracts and lifecycle
- [Plugin developer guide](PLUGIN_DEVELOPER_GUIDE.md) — implement, compose, test and operate a plugin.
- [Plugin test utilities](../packages/alhambra_plugin_test/README.md) — in-process test host and metadata, packaging, discovery and lifecycle conformance checks.
- [Plugin host lifecycle](../packages/alhambra_plugin_host/README.md) — dependency-aware startup/shutdown composition and reverse-order host resource disposal.
- [Plugin host readiness and health](PLUGIN_HOST_READINESS_AND_HEALTH.md) — read-only liveness/readiness projection, required/optional plugin policy, and infrastructure health contributors.
- [Plugin host health transport contract](PLUGIN_HOST_HEALTH_TRANSPORT_CONTRACT.md) — versioned JSON snapshot codec and desktop/server integration boundaries.
- [Plugin host services observability bridge](PLUGIN_HOST_SERVICES_OBSERVABILITY_BRIDGE.md) — adapters to generic health and metrics contracts, preserving separate liveness/readiness and bounded metric labels.
- [Plugin host health transition events](PLUGIN_HOST_HEALTH_TRANSITION_EVENTS.md) — semantic snapshot comparison, duplicate suppression, process-local ordering, and EventBus delivery boundaries.
- [Plugin packaging and discovery conformance](PLUGIN_PACKAGING_AND_DISCOVERY_CONFORMANCE.md) — manifest, lockfile, package header and compiled discovery boundaries.
- [Plugin package integrity and trust](PLUGIN_PACKAGE_INTEGRITY_AND_TRUST.md) — payload digest, signature verification adapters, publisher trust and key lifecycle.
- [Plugin capability negotiation](PLUGIN_CAPABILITY_NEGOTIATION.md) — version compatibility and required/optional resolution.
- [Dynamic capability activation](DYNAMIC_CAPABILITY_ACTIVATION.md) — runtime capability activation boundaries.
- [Plugin startup capability gate](PLUGIN_STARTUP_CAPABILITY_GATE.md) — startup preconditions and capability checks.
- [Plugin lifecycle checkpoints](PLUGIN_LIFECYCLE_CHECKPOINTS.md) — lifecycle persistence, reconciliation and explicit recovery.
- [Recovery archive adapter conformance](RECOVERY_ARCHIVE_ADAPTER_CONFORMANCE.md) — behavioral checks and production guarantees for host-provided archive stores.
- [Recovery archive format migrations](RECOVERY_ARCHIVE_FORMAT_MIGRATIONS.md) — explicit version paths, read-only previews, and verified copy migrations.
- [Portable recovery archive packages](RECOVERY_ARCHIVE_PACKAGES.md) — versioned JSON export, integrity verification, import preview, and conflict-safe archive transfer.
- [Capability provider registry](CAPABILITY_PROVIDER_REGISTRY.md) — provider registration and ownership.
- [Capability provider health and revocation](CAPABILITY_PROVIDER_HEALTH_AND_REVOCATION.md) — health signals and dependent capability impact.
- [Governed plugin revocation execution](GOVERNED_PLUGIN_REVOCATION_EXECUTION.md) — approval and execution semantics.
- [Durable plugin revocation recovery](DURABLE_PLUGIN_REVOCATION_RECOVERY.md) — journal, reconciliation and recovery decisions.
- [Transactional revocation audit outbox](TRANSACTIONAL_REVOCATION_AUDIT_OUTBOX.md) — atomic outcome/audit boundary and at-least-once dispatch.
- [PostgreSQL plugin revocation persistence](POSTGRES_PLUGIN_REVOCATION_PERSISTENCE.md) — multi-worker durable journal and SKIP LOCKED outbox claims.
- [Revocation persistence adapter conformance](REVOCATION_PERSISTENCE_ADAPTER_CONFORMANCE.md) — shared behavioral invariants for SQLite and PostgreSQL stores.
- [Revocation operations and inspection](REVOCATION_OPERATIONS_AND_INSPECTION.md) — read-only operational snapshots, metrics and safety boundaries.
- [Scoped revocation replay authorization](SCOPED_REVOCATION_REPLAY_AUTHORIZATION.md) — host identity, scope resolution, replay permission and approval gates.
- [Scoped revocation administrative operations](SCOPED_REVOCATION_ADMIN_OPERATIONS.md) — authorized scoped inspection and access-decision auditing.
- [Revocation scope ownership](REVOCATION_SCOPE_OWNERSHIP.md) — trusted scope assignment, immutable persistence, schema v4 migration and replay isolation.
- [Scoped revocation query architecture](SCOPED_REVOCATION_QUERY_ARCHITECTURE.md) — trusted scope propagation, database-native keyset pagination, snapshot semantics, migrations and retention sequence.
- [Audited dead-letter replay contract](REVOCATION_OPERATIONS_AND_INSPECTION.md#audited-dead-letter-replay-contract) — operator attribution, approval evidence and replay identity rules.

## Composition persistence and compatibility
- [Composition persistence and recovery](COMPOSITION_PERSISTENCE_AND_RECOVERY.md) — persistence boundaries and interrupted composition.
- [Composition schema compatibility](COMPOSITION_SCHEMA_COMPATIBILITY.md) — schema evolution and compatibility policy.

## Compatibility and SDK support
- [Minimum Dart SDK compatibility](MINIMUM_DART_SDK_COMPATIBILITY.md) — executable lower-bound and stable-SDK evidence for the initial foundational pure-Dart package set.
- [Flutter UI and adapter SDK compatibility](FLUTTER_UI_SDK_COMPATIBILITY.md) — package-level Flutter/Dart compatibility evidence for the UI and initial adapter group.
- [Flutter plugin native integration test strategy](FLUTTER_PLUGIN_INTEGRATION_TEST_STRATEGY.md) — requirements and staged plan for validating real platform-plugin behavior on supported operating systems.


- [Modular product composition and module organization M0](MODULAR_PRODUCT_COMPOSITION_M0.md) — classifies current module families, defines host-owned product profiles and dependency direction, and stages safe migration from legacy feature trees to optional capability plugins.

- [Module inventory and dependency audit M1](MODULE_INVENTORY_DEPENDENCY_AUDIT_M1.md)
- [Source dependency graph automation M1a](SOURCE_DEPENDENCY_GRAPH_M1A.md) — deterministic Dart import/export/part edges, route/provider registration hints, and exact-content candidate reporting with explicit scanner limitations. — records the 17 legacy module families, nested package boundaries, plugin examples, exact-blob duplicate candidates and source-tracing gates.

## Documentation conventions

Distinguish implemented behavior from proposals and experimental work. State host
responsibilities, failure semantics, security boundaries and concrete adapter guarantees.
Update this index whenever an architecture or developer document is added.

- [Transactional plugin installation](TRANSACTIONAL_PLUGIN_INSTALLATION.md) — verified package staging, bounded extraction, reversible promotion, journaling and rollback.
- [SQLite plugin installation journal and leases](SQLITE_PLUGIN_INSTALL_JOURNAL.md) — durable operation projection, append-only history, fenced CAS, worker leases and operational limits.
- [SQLite fenced installed-plugin store](SQLITE_INSTALLED_PLUGIN_STORE.md) — durable installed records, create-only writes, compare-and-remove, stable operation ownership and fencing.
- [SQLite plugin installation adapter](../packages/alhambra_plugin_install_sqlite/README.md) — package usage and supported guarantees.
- [Crash-safe local plugin installation filesystem](CRASH_SAFE_PLUGIN_INSTALL_FILESYSTEM.md) — fenced staging, promotion, rollback, ownership evidence and crash-recovery limits.
- [Transactional installation crash-recovery conformance](INSTALLATION_CRASH_RECOVERY_CONFORMANCE.md) — durable-adapter failure matrix, stale-worker takeover tests, recovery approvals, audit retention, archive catalog, verified archive restoration and guarantee boundaries.
- [Local plugin installation filesystem package](../packages/alhambra_plugin_install_filesystem/README.md) — adapter usage and operational constraints.

- [Recovery archive package authenticity](RECOVERY_ARCHIVE_PACKAGE_AUTHENTICITY.md) — host-owned detached signatures, trust policy, and authenticated import.
- [Recovery provenance and key governance](RECOVERY_PROVENANCE_AND_KEY_GOVERNANCE.md) — append-only archive operation history, chain verification, and signing-key lifecycle metadata.
- [Recovery provenance production readiness](RECOVERY_PROVENANCE_PRODUCTION_READINESS.md) — adapter conformance, externally signed checkpoints, and production deployment guidance.
- [Recovery provenance operational observability](RECOVERY_PROVENANCE_OPERATIONAL_OBSERVABILITY.md) — read-only timeline queries, chain/anchor/key health summaries, incident classification, and JSON audit exports.
- [Recovery audit cross-store snapshots](RECOVERY_AUDIT_CROSS_STORE_SNAPSHOTS.md) — independent store watermarks, explicit consistency levels, snapshot expiry and freshness validation.
- [Snapshot-bound recovery audit reports](RECOVERY_SNAPSHOT_BOUND_AUDIT_REPORTS.md) — guarded report generation and exports carrying the exact snapshot identity.
- [Recovery provenance host operations](RECOVERY_PROVENANCE_HOST_OPERATIONS.md) — startup/readiness, graceful shutdown, backup scheduling, restore verification, alerting, and deployment profiles.
- [SQLite recovery provenance persistence](SQLITE_RECOVERY_PROVENANCE_PERSISTENCE.md) — durable SQLite adapters, atomic append semantics, schema migration, diagnostics, WAL maintenance, and host deployment boundaries.
