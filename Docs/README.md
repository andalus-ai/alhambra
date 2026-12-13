# Alhambra documentation

This is the navigation entry point, not a second copy of the repository
README. Documentation is grouped by capability and ownership.

## Start here

- [Repository overview](../README.md)
- [Documentation structure and ownership](DOCUMENTATION_STRUCTURE.md)
- [Capability documentation map](capabilities/README.md)
- [Module and capability catalog](../modules/README.md)
- [Contributor instructions](../AGENTS.md)
- [Developer guidelines](DEVELOPER_GUIDELINES.md)
- [Plugin developer guide](PLUGIN_DEVELOPER_GUIDE.md)
- [Plugin-driven navigation M9](PLUGIN_DRIVEN_NAVIGATION_M9.md) — lifecycle-aware navigation contributions, owner-safe groups/items, live registry notifications and host composition guidance.
- [Adaptive plugin navigation presentation M10](ADAPTIVE_PLUGIN_NAVIGATION_PRESENTATION_M10.md) — responsive grouped navigation, stable active destination identity, plugin-removal reconciliation and empty-navigation handling.
- [Runtime-driven plugin navigation and view integration M11](PLUGIN_RUNTIME_NAVIGATION_VIEW_INTEGRATION_M11.md) — host-side projection from lifecycle-aware runtime contributions to Home/Admin/Workspace shell navigation, live view resolution and safe deactivation fallback.
- [Deep-link and workspace-aware plugin navigation M12](PLUGIN_DEEP_LINK_AND_WORKSPACE_NAVIGATION_M12.md) — canonical Home/Admin/Workspace URLs, Flutter Router parsing, workspace-bound restoration and owner-checked command dispatch.
- [Plugin navigation route migration and recovery M15](PLUGIN_NAVIGATION_ROUTE_MIGRATION_M15.md) — bounded host-owned aliases for renamed destinations, one-step migration and mandatory live-owner/workspace validation.
- [Plugin navigation workspace and Router lifecycle M16](PLUGIN_NAVIGATION_WORKSPACE_ROUTER_LIFECYCLE_M16.md) — workspace-switch route reconciliation, stale browser-history fencing and host-scope-aware Router state.
- [Plugin navigation persistence race safety M17](PLUGIN_NAVIGATION_PERSISTENCE_RACE_SAFETY_M17.md) — serialized preference writes, stale async-restore fencing and host persistence guarantees.
- [Plugin navigation versioned persistence contract M18](PLUGIN_NAVIGATION_VERSIONED_PERSISTENCE_M18.md) — host-supplied storage backend, versioned values, legacy migration and forward-compatible recovery.
- [Repository overview](../README.md)
- [Plugin navigation state lifecycle M13](PLUGIN_NAVIGATION_STATE_LIFECYCLE_M13.md) — trusted workspace switching, workspace-partitioned preference storage and safe restoration.
- [Plugin navigation Router integration M14](PLUGIN_NAVIGATION_ROUTER_INTEGRATION_M14.md) — host-owned RouterDelegate, route synchronization, browser history integration and unavailable destinations.

- [KY Gantt host integration conformance M16](GANTT_HOST_INTEGRATION_CONFORMANCE_M16.md) — adds a test-only reference host and conformance coverage for idempotency, stale revisions, tenant-partitioned state, and restart recovery; production adapters must verify the same invariants against real storage.

## Examples
- [Plugin host starter](../examples/plugin_host_starter/README.md)
- [KY Gantt plugin-host integration M17](GANTT_PLUGIN_HOST_INTEGRATION_M17.md) — composes Gantt through the existing compiled plugin lifecycle, view/navigation registries, and host-injected schedule providers.
- [KY Gantt public UI host boundary M18](GANTT_PUBLIC_UI_HOST_BOUNDARY_M18.md) — removes internal screen-path imports from the plugin host and establishes stable public package barrels for contracts and widgets.
- [Examples index](../examples/README.md) — all maintained examples.

## Architecture and ownership

- [Finance durable posting contract M1-G](FINANCE_DURABLE_POSTING_CONTRACT_M1G.md) — defines the storage-independent coordinator, commit receipt, idempotency, tenant/legal-entity/period isolation, audit/outbox atomicity and production verification gates.
- [Finance persistence record inventory M1-F](FINANCE_PERSISTENCE_INVENTORY_M1F.md) — records the journal, posted-ledger and approval snapshot shapes, unsafe enum/schema fallback behavior, host-storage unknowns and tenant-scope migration gates. Machine-readable inventory: [JSON](FINANCE_PERSISTENCE_INVENTORY_M1F.json).
- [Commerce POS outbox domain integration M20](COMMERCE_POS_OUTBOX_DOMAIN_INTEGRATION_M20.md) — integrates the M19 domain extraction onto the current main line while preserving legacy import facades and recording the remaining consumer-audit gate.
- [Finance posting lifecycle and caller trace M1-E](FINANCE_POSTING_LIFECYCLE_M1E.md) — traces the manual journal posting path and receivable/payable/period-close factories, identifies the non-atomic in-memory-to-snapshot flow, and defines durable coordinator acceptance gates.
- [Finance monetary serialization and persistence boundary audit M1-C](FINANCE_MONETARY_PERSISTENCE_AUDIT_M1C.md) — records confirmed legacy JSON amount shapes and separates source evidence from the still-unverified storage, event, export and downstream-consumer inventory.
- [Project scoped provider composition M2.13](PROJECT_SCOPED_PROVIDER_COMPOSITION_M2_13.md) — binds all four legacy Project snapshot repositories to one host-provided authenticated storage context while retaining the documented legacy fallback.
- [Project required host storage M2.14](PROJECT_REQUIRED_HOST_STORAGE_M2_14.md) — removes unresolved LocalDB coupling and makes authenticated host storage mandatory for all four legacy Project snapshot repositories.
- [Project snapshot migration safety M2.12](PROJECT_SNAPSHOT_MIGRATION_SAFETY_M2_12.md) — adds a non-destructive, verified migration primitive and scoped stores for all four known legacy snapshot streams; leaves provider cutover gated on host ownership proof.
- [Finance persistence and integration trace M1-D](FINANCE_PERSISTENCE_INTEGRATION_TRACE_M1D.md) — traces the current LocalDB snapshot paths, confirms hard-coded key defaults and unscoped whole-snapshot storage risks, and gates exact-money migration on host persistence, tenant isolation and transactional posting evidence.
- [Finance Money and Currency contract M2-A](FINANCE_MONEY_CONTRACT_M2A.md) — defines exact monetary value semantics, currency precision, explicit rounding, FX quote separation, serialization and safe migration boundaries.
- [Finance dependency and consumer audit M1](FINANCE_DEPENDENCY_CONSUMER_AUDIT_M1.md) — records package/API defects, confirmed Project/POS/Commerce/host consumers, ownership dispositions and the remaining checkout-backed reference-graph gate.
- [Finance module inventory and consolidation M0](FINANCE_MODULE_CONSOLIDATION_M0.md) — inventories legacy finance families, records ownership/duplicate evidence, and defines safe accounting-core and plugin-consolidation milestones.
- [Commerce POS outbox domain extraction M19](COMMERCE_POS_OUTBOX_DOMAIN_EXTRACTION_M19.md) — extracts immutable outbox state, activity and v1 codec into the pure-Dart POS domain package while preserving legacy import facades.
- [Commerce POS outbox persisted contract M18](COMMERCE_POS_OUTBOX_PERSISTED_CONTRACT_M18.md) — captures the v1 golden fixture and recovery/serialization invariants consumed by M19.
- [Commerce POS outbox error policy M17](COMMERCE_POS_OUTBOX_ERROR_POLICY_M17.md) — introduces a host-owned error-message policy and removes Kaysir/Dio dependencies from domain state/codec behavior.
- [Commerce POS payload envelope domain M16](COMMERCE_POS_PAYLOAD_ENVELOPE_DOMAIN_M16.md) — extracts the stable POS order payload value object into the pure Dart domain package while preserving the legacy mapper/import path.
- [Commerce POS host-owned outbox persistence M14](COMMERCE_POS_HOST_OWNED_OUTBOX_PERSISTENCE_M14.md) — removes the undeclared LocalDB dependency from the POS outbox and requires a durable host-injected persistence adapter.
- [KY Gantt crash-safe operation journal recovery M15](GANTT_OPERATION_JOURNAL_RECOVERY_M15.md) — adds write-ahead operation journaling, host-ledger reconciliation, safe restart replay, and edit blocking while outcomes are unknown.
- [KY Gantt task create/delete lifecycle M14](GANTT_TASK_CREATE_DELETE_M14.md) — adds host-allocated task identities, a host-backed create affordance, and revision-checked confirmed deletion through the shared operation lifecycle.
- [KY Gantt dependency clearing semantics M13](GANTT_DEPENDENCY_CLEAR_M13.md) — adds an explicit nullable dependency-clear intent and routes it through the existing revision-checked inspector command flow.
- [KY Gantt inspector host command integration M12](GANTT_INSPECTOR_HOST_COMMANDS_M12.md) — routes supported inspector edits through revision-checked host commands and the shared retry/conflict lifecycle.
- [KY Gantt shared schedule operation lifecycle M11](GANTT_SHARED_OPERATION_LIFECYCLE_M11.md) — centralizes single-flight execution, exact-operation retry, and stale-revision conflict handling for all Gantt command surfaces.
- [KY Gantt inspector command factories M10](GANTT_INSPECTOR_COMMAND_FACTORIES_M10.md) — validates revision-safe inspector updates, create/delete intents, progress/date constraints, and dependency integrity without prematurely enabling local-only UI writes.
- [Hardware module ownership and consolidation M1b](HARDWARE_MODULE_CONSOLIDATION_M1B.md) — traces the duplicated legacy trees, records the existing POS hardware plugin seam, and gates migration on import/route/provider/persistence compatibility evidence.
- [Hardware platform support strategy M2a](HARDWARE_PLATFORM_SUPPORT_M2A.md) — establishes mobile-first (Android/iOS), desktop-second and Web-third delivery, platform capability limits and validation gates.
- [Hardware module ownership and consolidation M1b](HARDWARE_MODULE_CONSOLIDATION_M1B.md)
- [Hardware source trace M1c](HARDWARE_SOURCE_TRACE_M1C.md) — inventories both hardware source trees, records the 24 paired paths and makes the pending full graph/consumer-trace evidence boundary explicit.
- [Hardware compatibility and consumer trace M1d](HARDWARE_COMPATIBILITY_TRACE_M1D.md) — records generated-source, settings-persistence, route and selected consumer findings, plus the existing host-injected plugin seam.
- [POS mobile barcode scanner M2](capabilities/hardware/POS_MOBILE_BARCODE_SCANNER_M2.md) — implements an optional Android/iOS camera adapter for the existing POS scanner port.
- [POS mobile host validation M2c](capabilities/hardware/POS_MOBILE_HOST_VALIDATION_M2C.md) — adds a host composition example and Android/iOS native compile smoke gates.
- [POS mobile scanner lifecycle race hardening M2d](capabilities/hardware/POS_MOBILE_SCANNER_LIFECYCLE_RACE_HARDENING_M2D.md) — prevents asynchronous camera startup from restoring an active scanning state after the app has left the foreground.
- [POS mobile scanner lifecycle generation fencing M2f](capabilities/hardware/POS_MOBILE_SCANNER_LIFECYCLE_GENERATION_FENCING_M2F.md) — also fences a pause/resume round trip that occurs before asynchronous native startup completes.
- [POS mobile physical-device release gate M2e](capabilities/hardware/POS_MOBILE_DEVICE_RELEASE_GATE_M2E.md) — defines Android/iOS device acceptance criteria and an evidence record template; no physical-device pass is implied.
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
- [Project legacy model migration audit M2.1](PROJECT_LEGACY_MODEL_MIGRATION_M2_1.md) — verified legacy model overlap, package/API gaps and safe migration sequence.
- [Project package public API recovery M2.2](PROJECT_PACKAGE_PUBLIC_API_RECOVERY_M2_2.md) — replaces generated package barrels with stable, deliberately bounded public APIs and documents remaining host-only migration blockers.
- [Project storage port isolation M2.3](PROJECT_STORAGE_PORT_ISOLATION_M2_3.md) — removes application database coupling and adds tenant/workspace/principal-scoped host persistence ports.
- [Project portfolio read boundary M2.5](PROJECT_PORTFOLIO_READ_BOUNDARY_M2_5.md) — adds a Flutter-independent portfolio record and scoped host-injected read port while preserving the legacy UI model and provider.
- [Project portfolio read session M2.6](PROJECT_PORTFOLIO_READ_SESSION_M2_6.md) — adds an async, scope-bound read lifecycle with refresh, stale-response protection and failure-state retention.
- [Project portfolio async provider M2.7](PROJECT_PORTFOLIO_ASYNC_PROVIDER_M2_7.md) — adds fail-closed host-injected providers for asynchronous portfolio and single-project reads; legacy synchronous screens remain explicitly unmigrated.
- [Project atomic host read binding M2.9](PROJECT_ATOMIC_HOST_READ_BINDING_M2_9.md) — pairs the authorized read adapter and trusted tenant/workspace/principal scope in one immutable host override.
- [Project portfolio host-composed read UI M2.8](PROJECT_PORTFOLIO_READ_UI_M2_8.md) — adds an embeddable async portfolio screen with loading, error/retry, empty, search and health-filter states.
- [Project legacy application extraction M2.4](PROJECT_LEGACY_EXTRACTION_M2_4.md) — records the legacy Project Management diagnostic set, classifies host/UI versus reusable code, and defines the safe portfolio read sequence.
- [Project module inventory and plugin boundary M0](PROJECT_MODULE_PLUGIN_INVENTORY_M0.md) — inventory, ownership proposal, duplicate audit and staged migration.
- [KY Gantt plugin boundary and consolidation M0](GANTT_PLUGIN_BOUNDARY_M0.md) — verified Gantt inventory, ownership matrix, coupling findings and staged extraction gates.
- [Component module consolidation baseline](COMPONENT_MODULE_CONSOLIDATION.md) — imported component groups, duplicate ownership candidates and plugin boundaries.
- [Legacy component plugin migration M1](COMPONENT_PLUGIN_MIGRATION_M1.md) — applies the Alhambra plugin pattern to the imported component tree.
- [Dashboard persistent preferences M12](DASHBOARD_PERSISTENT_PREFERENCES_M12.md) — host-owned tenant/user/workspace-scoped layout preferences with schema migration and optimistic concurrency.
- [Reusable dashboard presentation primitives M9](REUSABLE_DASHBOARD_PRESENTATION_M9.md) — neutral metric cards/grids and section composition to `alhambra_ui`.
- [Project Analytics provider UI M8](PROJECT_ANALYTICS_PROVIDER_UI_M8.md) — binds the typed host provider to visitor analytics with real metrics and timezone-aware date selection.
- [Project Analytics read model contract M7](PROJECT_ANALYTICS_READ_MODEL_M7.md) — typed host-owned analytics query and read models.
- [Project Analytics Tenun migration M6](PROJECT_ANALYTICS_TENUN_M6.md) — routes analytics charts through the host-provided Tenun catalog.
- [Project Dashboard Tenun migration M5](PROJECT_DASHBOARD_TENUN_M5.md) — migrates Performance Overview charts to the host-provided Tenun catalog.
- [Legacy dashboard chart migration M4](LEGACY_DASHBOARD_CHART_MIGRATION_M4.md) — strict conversion of the supported legacy GChart subset to native Tenun JSON.
- [Tenun dashboard composition M3](TENUN_DASHBOARD_COMPOSITION_M3.md) — responsive host-composed dashboard chart grid and incremental migration policy.
- [Tenun chart integration M2](TENUN_CHART_INTEGRATION_M2.md) — Tenun chart engine and optional Alhambra plugin adapter.
- [Commerce POS legacy audit and hardware boundary M9](COMMERCE_POS_LEGACY_AUDIT_M9.md) — consolidates POS contracts and introduces vendor-neutral host ports.
- [Commerce POS outbox corruption safety M11](COMMERCE_POS_OUTBOX_CORRUPTION_SAFETY_M11.md) — fails closed on corrupt/incompatible offline-order snapshots.
- [Commerce POS secure key injection M12](COMMERCE_POS_SECURE_KEY_INJECTION_M12.md) — host-overridable asynchronous encryption-key provider.
- [Commerce POS LocalDB migration readiness M13](COMMERCE_POS_LOCALDB_MIGRATION_READINESS_M13.md) — records missing LocalDB dependency/runtime evidence and safe key-rotation prerequisites.
- [Commerce Catalog duplicate consolidation M10](COMMERCE_CATALOG_DUPLICATE_CONSOLIDATION_M10.md) — one canonical legacy Catalog provider implementation with deprecated forwarding exports.
- [Commerce POS plugin boundary M8](COMMERCE_POS_PLUGIN_M8.md) — host-composed POS terminal shell and capability ownership.
- [Commerce plugin boundaries](COMMERCE_PLUGIN_BOUNDARIES.md) — commerce capability ownership, plugin composition rules and duplicate inventory.
- [Commerce plugin contracts M2](COMMERCE_PLUGIN_CONTRACTS_M2.md) — compiled Catalog plugin contract and host-injected read port.
- [Commerce Catalog host integration M3](COMMERCE_PLUGIN_HOST_INTEGRATION_M3.md) — bounded host query adapter and lifecycle tests.
- [Commerce Catalog legacy integration M4](COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md) — Product/Catalog service audit and migration gates.
- [Commerce Ordering plugin M5](COMMERCE_ORDERING_PLUGIN_M5.md) — host-composed Cart, Checkout and Order ports.
- [Commerce Ordering host integration M6](COMMERCE_ORDERING_HOST_INTEGRATION_M6.md) — audited legacy providers and tenant-scoped host-service gates.
- [Commerce Checkout expiry guard M7](COMMERCE_CHECKOUT_EXPIRY_GUARD_M7.md) — blocks submission from expired fulfillment quotes.
- [Package architecture guardrails](PACKAGE_ARCHITECTURE_GUARDRAILS.md) — manifest/source dependency validation, cycle detection and neutral UI boundaries.
- [Foundation architecture baseline](FOUNDATION_ARCHITECTURE_BASELINE.md) — package inventory, ownership rules, dependency boundaries and API maturity.
- [Package API and compatibility governance](PACKAGE_API_COMPATIBILITY_GOVERNANCE.md) — SemVer, deprecation windows and release review checklist.
- [Identity authorization security contract](IDENTITY_AUTHORIZATION_SECURITY.md) — fail-closed behavior, principal trust boundaries, audit sink semantics and production limitations.
- [Identity SQLite adapters](../packages/alhambra_identity_sqlite/README.md) — durable single-host membership, role, and authorization-audit persistence.
- [Jezaku host integration contract](JEZAKU_HOST_INTEGRATION_CONTRACT.md) — consumer responsibilities, dependency pinning, backend authority and adoption gates.
- [UI package boundaries](ALHAMBRA_UI_PACKAGE_BOUNDARIES.md) — dependency direction and presentation-only rules.
- [Application host composition](APPLICATION_HOST_COMPOSITION.md) — product ownership, profiles, layout selection and composition roots.
- [Reusable Home and Admin shell composition M4](REUSABLE_HOME_ADMIN_SHELL_COMPOSITION_M4.md) — shell-independent modules, distinct Home/Admin experiences and shared layouts.
- [Home experience implementation M5](HOME_EXPERIENCE_M5.md) — reusable HomeShell API and host-composed content slots.
- [Admin experience implementation M6](ADMIN_EXPERIENCE_M6.md) — reusable AdminShell API and responsive administration slots.
- [Plugin shell-region activation and host composition M7](PLUGIN_SHELL_REGION_ACTIVATION_M7.md) — plugin-owned shell-region registration and lifecycle cleanup.
- [Home and Admin plugin host composition M8](HOME_ADMIN_PLUGIN_HOST_COMPOSITION_M8.md) — one runtime-activated feature view rendered in both shells.
- [Explicit plugin bundle composition](PLUGIN_BUNDLE_COMPOSITION.md) — compiled host-supplied bundles and activation failures.
- [Layout plugin extensibility](LAYOUT_PLUGIN_EXTENSIBILITY.md) — layout extension contracts and compatibility.

## Capability documentation

- [Foundation, composition and plugin runtime](capabilities/README.md#foundation-and-application-composition)
- [UI, layouts, Home and Admin](capabilities/README.md#ui-layouts-home-and-admin)
- [Commerce and POS](capabilities/README.md#commerce-and-pos)
- [Project and Gantt](capabilities/README.md#project-and-gantt)
- [Identity, security and authorization](capabilities/README.md#identity-security-and-authorization)
- [Hardware and device integration](capabilities/README.md#hardware-and-device-integration)
- [Workspace, storage, installation and recovery](capabilities/README.md#workspace-storage-installation-and-recovery)

## Cross-cutting engineering

- [Flutter SDK compatibility](FLUTTER_UI_SDK_COMPATIBILITY.md)
- [Native plugin integration strategy](FLUTTER_PLUGIN_INTEGRATION_TEST_STRATEGY.md)
- [Minimum Dart SDK compatibility](MINIMUM_DART_SDK_COMPATIBILITY.md)
- [Package architecture guardrails](PACKAGE_ARCHITECTURE_GUARDRAILS.md)
- [Package API and compatibility governance](PACKAGE_API_COMPATIBILITY_GOVERNANCE.md)

## Examples

- [Examples index](../examples/README.md)
- [Plugin host starter](../examples/plugin_host_starter/README.md)

Historical milestone and audit documents remain in their existing locations
while they are migrated incrementally. The capability map is the canonical
navigation layer; do not add another long inventory to this file.
