# Alhambra documentation

- [Persistence and Bootstrap Capability Ownership M41](architecture/PERSISTENCE_BOOTSTRAP_CAPABILITY_OWNERSHIP_M41.md) — records canonical owners for existing storage, lifecycle, backup, recovery and POS bootstrap capabilities; prevents duplicate generic packages and defines extraction gates.

- [Cache consumer full source trace M26](architecture/CACHE_CONSUMER_SOURCE_TRACE_M26.md) — reviews all 64 M24 candidates and distinguishes actual generic-cache contracts/adapters from unrelated persistence APIs and lexical false positives.
- [Cache consumer source trace M25](architecture/CACHE_CONSUMER_SOURCE_TRACE_M25.md) — traces ObjectBox session/transcript/attachment ownership and records why a generic cache wrapper cannot provide tenant isolation.
- [Cache consumer inventory M24](architecture/CACHE_CONSUMER_INVENTORY_M24.md) — introduces a tested lexical scanner and CI artifact for generic cache imports/symbols, with explicit exclusions and manual-review boundaries.\n- [Cache source inventory M23](architecture/CACHE_SOURCE_INVENTORY_M23.md) — records the complete repository tree census, directly inspected cache contracts/adapters and non-cache persistence boundaries; documents the remaining full-checkout call-site tracing gap.
- [Cache ownership consumer audit M22](architecture/CACHE_OWNERSHIP_CONSUMER_AUDIT_M22.md) — classifies inspected cache and persistence consumers, records why no generic-cache migration was safe yet, and defines adoption gates for tenant-aware consumers.

This is the navigation entry point, not a second copy of the repository
README. Documentation is grouped by capability and ownership.

- [Package & Capability Catalog](PACKAGE_CAPABILITY_CATALOG.md) — required central registry and reuse reference for all packages, source-only modules, adapters, UI contributions and vertical compositions.\n- [Commerce ownership and consolidation M1](architecture/COMMERCE_OWNERSHIP_CONSOLIDATION_M1.md) — establishes commercial capability ownership, cross-family reuse, legacy source dispositions and evidence-gated migration.\n- [Commerce source and dependency audit M2](architecture/commerce/COMMERCE_SOURCE_DEPENDENCY_AUDIT_M2.md) — records current source inventory, exact duplicate evidence, targeted Product/Inventory/POS/Hardware findings and safe migration gates.\n- [Commerce Catalog provider boundary M3](architecture/commerce/COMMERCE_CATALOG_PROVIDER_BOUNDARY_M3.md) — records the canonical provider plus deprecated forwarding import, Product model ownership gaps and the still-unimplemented tenant-scoped host query seam.
- [Commerce Catalog query contract and legacy integration M4](architecture/commerce/COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md) — adds bounded typed page queries, filter normalization, opaque cursor handling and host authorization boundaries while keeping production service integration gated.
- [Commerce Catalog host authorization and query integration audit M5](architecture/commerce/COMMERCE_CATALOG_HOST_AUTHORIZATION_M5.md) — audits current Identity, Product and Sales Channel contracts; records why a production host adapter remains blocked and defines the required security/query tests.

- [Realtime core foundation RT-02](architecture/REALTIME_CORE_FOUNDATION_RT02.md) — extends the existing `alhambra_network` owner with a versioned envelope, JSON codec, typed protocol errors, in-process dispatcher and local subscription-intent registry; transport/runtime work remains separate.

- [WebSocket transport adapter RT-03](architecture/WEBSOCKET_TRANSPORT_ADAPTER_RT03.md) — adds an injected platform connector and lifecycle-aware WebSocket adapter while keeping platform bindings and reliability policies outside the pure-Dart core.

- [Realtime session handshake and liveness RT-04](architecture/REALTIME_SESSION_HANDSHAKE_RT04.md) — negotiates a supported protocol version before application traffic and defines ping/pong liveness deadlines above the WebSocket transport.

- [Realtime server subscription recovery contract RT-09](architecture/REALTIME_SERVER_SUBSCRIPTION_CONTRACT_RT09.md) — defines versioned resume metadata, durable sequence semantics, explicit retention failures and race-free replay-to-live handoff.\n\n- [Realtime backend conformance harness RT-10](architecture/REALTIME_BACKEND_CONFORMANCE_RT10.md) — provides reusable test-support APIs and black-box backend scenarios for sequence durability, replay ordering, cursor failures and tenant isolation.\n\n- [Realtime protocol contract RT-01](architecture/REALTIME_PROTOCOL_CONTRACT_RT01.md) — transport-neutral message envelope, versioning, subscriptions, delivery/recovery, security, backpressure and conformance requirements; specification only, implementation pending audit.

- [POS mobile host composition replacement race M2g](capabilities/hardware/POS_MOBILE_HOST_COMPOSITION_SWAP_M2G.md)

- [POS mobile adapter teardown race M2h](capabilities/hardware/POS_MOBILE_ADAPTER_TEARDOWN_RACE_M2H.md)
- [POS mobile CI remediation M2i](capabilities/hardware/POS_MOBILE_CI_REMEDIATION_M2I.md)
- [POS mobile scanner stream recovery M2j](capabilities/hardware/POS_MOBILE_SCANNER_STREAM_RECOVERY_M2J.md)

- [Project portfolio filtering and cursor pagination M2.25](PROJECT_PORTFOLIO_PAGINATION_CONTRACT_M2_25.md) — optional versioned page-read contract, cursor integrity, ordering and rollout gates.

- [Project portfolio keyset pagination implementation M2.26](PROJECT_PORTFOLIO_PAGINATION_IMPLEMENTATION_M2_26.md) — optional page-read API, authenticated host cursor codec, bounded SQLite keyset queries and conformance tests.\n- [Project portfolio pagination host-integration audit M2.27](PROJECT_PORTFOLIO_PAGINATION_HOST_INTEGRATION_AUDIT_M2_27.md) — records the current source/CI blockers and the acceptance gates before host authorization, stale-request fencing and incremental UI integration.

## Start here

- [Project source extraction recovery M35](architecture/project-schedule/PROJECT_SOURCE_EXTRACTION_RECOVERY_M35.md) — traces the `detach project` commit and verifies that the destination repository currently contains only its README.
- [Project Schedule implementation readiness M34](architecture/project-schedule/PROJECT_SCHEDULE_IMPLEMENTATION_READINESS_M34.md) — records the package implementation gates pending source recovery.
- [Kitchen board responsive composition M19](architecture/fnb/FNB_KITCHEN_RESPONSIVE_COMPOSITION_M19.md) — verifies mobile, tablet and desktop station/ticket pane composition without adding a new layout abstraction.
- [Kitchen ticket accessibility M22](architecture/fnb/FNB_KITCHEN_TICKET_ACCESSIBILITY_M22.md) — preserves full item, modifier, dietary and note context in ticket-card semantics and enforces 48px action targets under large-text mobile layouts.
- [Kitchen board focus retention M24](architecture/fnb/FNB_KITCHEN_FOCUS_RETENTION_M24.md) — gives station/ticket cards identity-based keys and verifies keyboard focus survives a ticket priority reorder.
- [Kitchen operator feedback and selection announcements M25](architecture/fnb/FNB_KITCHEN_OPERATOR_FEEDBACK_M25.md) — announces explicit ticket selections once at the board boundary while preserving the existing action-outcome live region and suppressing refresh noise.
- [Kitchen selected-ticket lifecycle recovery M26](architecture/fnb/FNB_KITCHEN_SELECTION_RECOVERY_M26.md) — clears a ticket that closes or disappears without selecting an unrelated replacement, and gives operators a clear queue recovery prompt.
- [Kitchen board focus order and semantic navigation M23](architecture/fnb/FNB_KITCHEN_FOCUS_ORDER_SEMANTIC_NAVIGATION_M23.md) — groups station and ticket pane keyboard traversal, marks pane headings semantically and avoids noisy live announcements.
- [Kitchen board responsive composition M19](architecture/fnb/FNB_KITCHEN_RESPONSIVE_COMPOSITION_M19.md) — verifies mobile, tablet and desktop station/ticket pane composition without adding a new layout abstraction.\n- [Kitchen board focus order and semantic navigation M23](architecture/fnb/FNB_KITCHEN_FOCUS_ORDER_SEMANTIC_NAVIGATION_M23.md) — groups station and ticket pane keyboard traversal, marks pane headings semantically and avoids noisy live announcements.

- [Project Schedule implementation readiness M34](architecture/project-schedule/PROJECT_SCHEDULE_IMPLEMENTATION_READINESS_M34.md) — records why package implementation is blocked until the canonical Project source tree, identifiers and consumers are recovered and verified.

- [Neutral foundation, shared infrastructure and capability boundaries M1](architecture/NEUTRAL_FOUNDATION_AND_CAPABILITY_BOUNDARIES_M1.md) — defines ownership for framework foundation, optional infrastructure, business capabilities and product/application composition; establishes safe consolidation gates without moving packages.
- [Neutral foundation consolidation M2 inventory](architecture/PACKAGE_CAPABILITY_OWNERSHIP_M2.md)
- [Source dependency closure M2b](architecture/SOURCE_DEPENDENCY_CLOSURE_M2B.md) — closes CI trigger gaps for legacy modules, app host and architecture documentation; defines source-graph review and consolidation gates. — refreshes the 115-manifest repository inventory, records provisional package ownership and reconciles existing dependency-scanner/capability audits.

- [Deployment profile foundation M1](capabilities/foundation/DEPLOYMENT_PROFILES_M1.md) — pure-Dart deployment profile contracts, resolver, capability preflight and host integration boundaries.
- [Deployment profile host bootstrap integration M2](capabilities/foundation/DEPLOYMENT_PROFILE_HOST_BOOTSTRAP_M2.md) — wires profile resolution and fail-closed capability validation into the transitional Flutter host before storage/provider/plugin startup.
- [Deployment profile demo implementation M3](capabilities/foundation/DEPLOYMENT_PROFILE_DEMO_M3.md) — adds isolated demo storage, deterministic synthetic fixtures, idempotent seeding and a demo-only reset service.
- [Deployment profile plugin demo contributions M3b](capabilities/foundation/DEPLOYMENT_PROFILE_DEMO_M3B.md) — adds the opt-in plugin fixture contract, per-plugin schema namespaces and host-managed reconciliation.
- [Deployment profile Catalog demo composition M3d](capabilities/foundation/DEPLOYMENT_PROFILE_CATALOG_DEMO_M3D.md) — adds a host-owned, namespace-scoped Catalog demo reader and profile-specific plugin composition while preserving injected production readers.

- [Repository overview](../README.md)
- [Documentation structure and ownership](DOCUMENTATION_STRUCTURE.md)
- [Agent guidance index](agent-guidance/README.md) — detailed repository-wide agent policies split by architecture, security, modules, engineering, localization and operations.
- [Operations documentation](operations/README.md) — operational runbooks, SDK/platform evidence and release procedures.
- [Capability documentation map](capabilities/README.md)\n- [Capability documentation contract template](capabilities/CAPABILITY_DOCUMENTATION_TEMPLATE.md) — reusable contract outline for capability ownership, layering, composition and verification.\n- [Capability documentation adoption audit M4](capabilities/CAPABILITY_DOCUMENTATION_ADOPTION_AUDIT_M4.md) — current documentation gap inventory and phased adoption priorities.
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
- [Plugin navigation SharedPreferences host adapter M19](PLUGIN_NAVIGATION_SHARED_PREFERENCES_HOST_ADAPTER_M19.md) — bridges the shared KeyValueStore abstraction to the existing cross-platform preferences adapter without adding storage coupling to plugin API/runtime/UI.
- [Plugin navigation cross-platform verification M21](PLUGIN_NAVIGATION_CROSS_PLATFORM_VERIFICATION_M21.md) — adds Dart VM and Chrome execution lanes for the SharedPreferences adapter and documents the limits of platform durability claims.
- [Platform-neutral compiled plugin discovery M22](PLUGIN_HOST_PLATFORM_NEUTRAL_DISCOVERY_M22.md) — separates compiled plugin startup metadata from filesystem discovery and adds a web build acceptance gate for the starter host.
- [Plugin navigation host lifecycle persistence M20](PLUGIN_NAVIGATION_HOST_LIFECYCLE_PERSISTENCE_M20.md) — wires versioned navigation preference restore/persist into host startup, shell changes and application lifecycle.
- [Repository overview](../README.md)
- [Plugin navigation state lifecycle M13](PLUGIN_NAVIGATION_STATE_LIFECYCLE_M13.md) — trusted workspace switching, workspace-partitioned preference storage and safe restoration.
- [Plugin navigation Router integration M14](PLUGIN_NAVIGATION_ROUTER_INTEGRATION_M14.md) — host-owned RouterDelegate, route synchronization, browser history integration and unavailable destinations.

- [KY Gantt workspace state isolation M19](GANTT_WORKSPACE_STATE_ISOLATION_M19.md) — separates viewport/selection/search presentation state from the legacy local task store while retaining a compatibility facade.
- [KY Gantt host integration conformance M16](GANTT_HOST_INTEGRATION_CONFORMANCE_M16.md) — adds a test-only reference host and conformance coverage for idempotency, stale revisions, tenant-partitioned state, and restart recovery; production adapters must verify the same invariants against real storage.

- [Dashboard persistent preferences M12](DASHBOARD_PERSISTENT_PREFERENCES_M12.md) — versioned host-owned dashboard layout preference contract.
- [Dashboard persistent preferences M13](DASHBOARD_PERSISTENT_PREFERENCES_M13.md) — transactional SQLite-backed implementation with compare-and-set writes and platform durability boundaries.
- [SQLite connection transaction safety M15](SQLITE_CONNECTION_TRANSACTION_SAFETY_M15.md) — serializes shared-connection operations, scopes transaction handles to callbacks, and adds focused Dart VM validation.
- [Mobile SQLite adapter readiness M16](MOBILE_SQLITE_ADAPTER_READINESS_M16.md) — defines a separate optional Flutter SQLite adapter boundary, shared Database contract requirements, and Android/iOS evidence gates.
- [Flutter SQLite adapter implementation M17](MOBILE_SQLITE_ADAPTER_IMPLEMENTATION_M17.md) — adds the optional sqflite adapter implementing the shared database contract, with FFI-backed contract tests and explicit mobile verification limits.
- [Dashboard persistent preferences M14](DASHBOARD_PERSISTENT_PREFERENCES_M14.md) — audits existing storage adapters, records the verified platform gaps, and defines the backend conformance gates before cross-platform rollout.

## Examples
- [Plugin host starter](../examples/plugin_host_starter/README.md)
- [KY Gantt plugin-host integration M17](GANTT_PLUGIN_HOST_INTEGRATION_M17.md) — composes Gantt through the existing compiled plugin lifecycle, view/navigation registries, and host-injected schedule providers.
- [KY Gantt public UI host boundary M18](GANTT_PUBLIC_UI_HOST_BOUNDARY_M18.md) — removes internal screen-path imports from the plugin host and establishes stable public package barrels for contracts and widgets. — runnable Flutter host demonstrating plugin activation and contribution registration.
- [Examples index](../examples/README.md) — all maintained examples.

- [Dart package boundary scanner correctness M24](architecture/DART_PACKAGE_BOUNDARY_SCANNER_M24.md) — avoids treating directive-like text inside comments and strings as Dart imports/exports, while preserving actual boundary checks.
- [Dart package boundary scanner nested-comment correctness M25](architecture/DART_PACKAGE_BOUNDARY_SCANNER_M25.md) — handles Dart's nested block comments so fake directives inside outer comments remain ignored.
- [Plugin host Web scaffold and focused CI formatting M23](architecture/PLUGIN_HOST_WEB_PLATFORM_M23.md) — adds the Flutter Web bootstrap entry point and scopes formatting CI to changed Dart files without hiding package architecture debt.

## Architecture and ownership

- [Commerce POS secure-store key adapter M23](COMMERCE_POS_SECURE_STORE_KEY_ADAPTER_M23.md) — connects the shared SecureStore contract to the POS key resolver with fail-closed missing-key behavior; does not perform key migration or database encryption.

- [Commerce POS outbox persistence lifecycle M22](COMMERCE_POS_OUTBOX_PERSISTENCE_LIFECYCLE_M22.md) — serializes asynchronous snapshot writes, preserves local mutations during hydration, and makes persistence failures observable without claiming concrete storage durability.

- [Commerce POS outbox storage and encryption safety audit M21](COMMERCE_POS_OUTBOX_STORAGE_ENCRYPTION_AUDIT_M21.md) — records the verified host-storage boundary, legacy key risk, plaintext SQLite limitation and non-destructive migration gates.
- [Commerce POS outbox consumer migration M20](COMMERCE_POS_OUTBOX_CONSUMER_MIGRATION_M20.md) — migrates production consumers to the canonical POS domain package while retaining legacy import compatibility.

- [Finance durable posting contract M1-G](FINANCE_DURABLE_POSTING_CONTRACT_M1G.md) — defines the storage-independent coordinator, commit receipt, idempotency, tenant/legal-entity/period isolation, audit/outbox atomicity and production verification gates.
- [Finance persistence record inventory M1-F](FINANCE_PERSISTENCE_INVENTORY_M1F.md) — records the journal, posted-ledger and approval snapshot shapes, unsafe enum/schema fallback behavior, host-storage unknowns and tenant-scope migration gates. Machine-readable inventory: [JSON](FINANCE_PERSISTENCE_INVENTORY_M1F.json).
- [Commerce POS outbox domain integration M20](COMMERCE_POS_OUTBOX_DOMAIN_INTEGRATION_M20.md) — integrates the M19 domain extraction onto the current main line while preserving legacy import facades and recording the remaining consumer-audit gate.
- [Finance posting lifecycle and caller trace M1-E](FINANCE_POSTING_LIFECYCLE_M1E.md) — traces the manual journal posting path and receivable/payable/period-close factories, identifies the non-atomic in-memory-to-snapshot flow, and defines durable coordinator acceptance gates.
- [Finance monetary serialization and persistence boundary audit M1-C](FINANCE_MONETARY_PERSISTENCE_AUDIT_M1C.md) — records confirmed legacy JSON amount shapes and separates source evidence from the still-unverified storage, event, export and downstream-consumer inventory.
- [Project scoped provider composition M2.13](PROJECT_SCOPED_PROVIDER_COMPOSITION_M2_13.md) — binds all four legacy Project snapshot repositories to one host-provided authenticated storage context while retaining the documented legacy fallback.
- [Project required host storage M2.14](PROJECT_REQUIRED_HOST_STORAGE_M2_14.md) — removes unresolved LocalDB coupling and makes authenticated host storage mandatory for all four legacy Project snapshot repositories.
- [Project legacy storage migration readiness M2.15](PROJECT_LEGACY_STORAGE_READINESS_M2_15.md) — audits the old-source/host boundary, records why migration remains blocked, and defines provenance, ownership, validation and resumability gates.
- [Project typed legacy snapshot source outcomes M2.16](PROJECT_TYPED_LEGACY_SOURCE_OUTCOMES_M2_16.md) — hardens migration reads so confirmed absence is distinct from corrupt, undecryptable, unauthorized, unowned or unavailable source data.
- [Project host composition audit M2.17](PROJECT_HOST_COMPOSITION_AUDIT_M2_17.md) — verifies that the standalone host does not yet compose Project Management, identifies the missing adapter dependency path, and gates safe opt-in integration.
- [Project snapshot migration safety M2.12](PROJECT_SNAPSHOT_MIGRATION_SAFETY_M2_12.md) — adds a non-destructive, verified migration primitive and scoped stores for all four known legacy snapshot streams; leaves provider cutover gated on host ownership proof.
- [Finance persistence and integration trace M1-D](FINANCE_PERSISTENCE_INTEGRATION_TRACE_M1D.md) — traces the current LocalDB snapshot paths, confirms hard-coded key defaults and unscoped whole-snapshot storage risks, and gates exact-money migration on host persistence, tenant isolation and transactional posting evidence.
- [Finance Money and Currency contract M2-A](FINANCE_MONEY_CONTRACT_M2A.md) — defines exact monetary value semantics, currency precision, explicit rounding, FX quote separation, serialization and safe migration boundaries.
- [Finance dependency and consumer audit M1](FINANCE_DEPENDENCY_CONSUMER_AUDIT_M1.md) — records package/API defects, confirmed Project/POS/Commerce/host consumers, ownership dispositions and the remaining checkout-backed reference-graph gate.
- [Finance module inventory and consolidation M0](FINANCE_MODULE_CONSOLIDATION_M0.md) — inventories legacy finance families, records ownership/duplicate evidence, and defines safe accounting-core and plugin-consolidation milestones.
- [Commerce POS outbox domain extraction M19](COMMERCE_POS_OUTBOX_DOMAIN_EXTRACTION_M19.md) — extracts immutable outbox state, activity and v1 codec into the pure-Dart POS domain package while preserving legacy import facades.
- [Commerce POS outbox persisted contract M18](COMMERCE_POS_OUTBOX_PERSISTED_CONTRACT_M18.md) — captures the v1 golden fixture and recovery/serialization invariants consumed by M19.
- [Commerce POS outbox error policy M17](COMMERCE_POS_OUTBOX_ERROR_POLICY_M17.md) — introduces a host-owned error-message policy and removes Kaysir/Dio dependencies from domain state/codec behavior.
- [Commerce POS payload envelope domain M16](COMMERCE_POS_PAYLOAD_ENVELOPE_DOMAIN_M16.md) — extracts the stable POS order payload value object into a pure Dart package while preserving the legacy mapper/import path.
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
- [POS mobile scanner lifecycle race hardening M2d](capabilities/hardware/POS_MOBILE_SCANNER_LIFECYCLE_M2D.md) — prevents asynchronous camera startup from restoring an active scanning state after the app has left the foreground.
- [POS mobile scanner lifecycle generation fencing M2f](capabilities/hardware/POS_MOBILE_SCANNER_LIFECYCLE_GENERATION_M2F.md) — also fences a pause/resume round trip that occurs before asynchronous native startup completes.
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
- [Project legacy model migration audit M2.1](PROJECT_LEGACY_MODEL_MIGRATION_M2_1.md) — verified legacy model overlap, package manifest/public API gaps and safe migration sequence.
- [Project package public API recovery M2.2](PROJECT_PACKAGE_PUBLIC_API_M2_2.md) — replaces generated package barrels with stable, deliberately bounded public APIs and documents remaining legacy migration blockers.
- [Project storage port isolation M2.3](PROJECT_STORAGE_PORT_ISOLATION_M2_3.md) — removes application database coupling and adds tenant/workspace/principal-scoped host persistence ports.
- [Project portfolio read boundary M2.5](PROJECT_PORTFOLIO_READ_BOUNDARY_M2_5.md) — adds a Flutter-independent portfolio record and scoped host-injected read port while preserving the legacy UI model and provider.
- [Project portfolio read session M2.6](PROJECT_PORTFOLIO_READ_SESSION_M2_6.md) — adds an async, scope-bound read lifecycle with refresh, stale-response protection and failure-state retention.
- [Project portfolio async provider M2.7](PROJECT_PORTFOLIO_ASYNC_PROVIDER_M2_7.md) — adds fail-closed host-injected Riverpod providers for asynchronous portfolio and single-project reads; legacy synchronous screens remain explicitly unmigrated.
- [Project atomic host read binding M2.9](PROJECT_ATOMIC_HOST_READ_BINDING_M2_9.md) — pairs the authorized read adapter and trusted tenant/workspace/principal scope in one immutable host override, preserving granular-provider compatibility.
- [Project portfolio host-composed read UI M2.8](PROJECT_PORTFOLIO_READ_UI_M2_8.md) — adds an embeddable async portfolio screen with loading, error/retry, empty, search and health-filter states.
- [Project legacy application extraction M2.4](PROJECT_LEGACY_EXTRACTION_M2_4.md) — records the failing guard's 134-file Project Management diagnostic set, classifies host/UI versus reusable code, and defines the safe portfolio read-path extraction sequence.
- [Project module inventory and plugin boundary M0](PROJECT_MODULE_PLUGIN_INVENTORY_M0.md) — package inventory, legacy app boundary, ownership proposal, duplicate-audit queue and staged plugin migration.
- [KY Gantt plugin boundary and consolidation M0](GANTT_PLUGIN_BOUNDARY_M0.md) — verified Gantt package inventory, ownership matrix, coupling/duplication findings and staged plugin extraction gates.
- [Component module consolidation baseline](COMPONENT_MODULE_CONSOLIDATION.md) — inventory of imported component groups, duplicate ownership candidates, plugin boundaries and staged migration.
- [Legacy component plugin migration M1](COMPONENT_PLUGIN_MIGRATION_M1.md) — applies the existing Alhambra plugin pattern to the imported component tree and defines package, ownership, duplicate-removal and validation gates.
- [Dashboard persistent preferences M12](DASHBOARD_PERSISTENT_PREFERENCES_M12.md) — host-owned tenant/user/workspace-scoped layout preferences with schema migration and optimistic concurrency.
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

## Capability documentation

- [Foundation, composition and plugin runtime](capabilities/README.md#foundation-and-application-composition)
- [UI, layouts, Home and Admin](capabilities/README.md#ui-layouts-home-and-admin)
- [Commerce and POS](capabilities/README.md#commerce-and-pos)
- [Project and Gantt](capabilities/README.md#project-and-gantt)
- [Identity, security and authorization](capabilities/README.md#identity-security-and-authorization)
- [Hardware and device integration](capabilities/README.md#hardware-and-device-integration)
- [Workspace, storage, installation and recovery](capabilities/README.md#workspace-storage-installation-and-recovery)

## Cross-cutting engineering

- [Adapter integration and host adoption audit M8](capabilities/platform-adapters/ADAPTER_INTEGRATION_HOST_ADOPTION_AUDIT_M8.md) — compares package documentation, CI/native evidence and actual starter-host composition.
- [Platform adapter ownership and compatibility matrix M7](capabilities/platform-adapters/PLATFORM_ADAPTER_OWNERSHIP_COMPATIBILITY_M7.md) — package ownership, SDK boundaries, platform claim rules and native verification gaps.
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

- [KY Gantt plugin-host integration M17](GANTT_PLUGIN_HOST_INTEGRATION_M17.md) — composes Gantt through the existing compiled plugin lifecycle, view/navigation registries, and host-injected schedule providers.
- [KY Gantt legacy schedule-state retirement M20](GANTT_LEGACY_STATE_RETIREMENT_M20.md) — adds an architecture test preventing active screens from depending on the retired local task store while preserving compatibility APIs pending a full consumer audit.

- [Finance posting adapter conformance fixture M1-I](FINANCE_POSTING_ADAPTER_CONFORMANCE_M1I.md) — adds test-only conformance scenarios for idempotency, concurrency, tenant/legal-entity isolation, period revision conflicts and abort/retry; not a production database adapter.
- [Finance posting coordinator contract implementation M1-H](FINANCE_POSTING_COORDINATOR_M1H.md) — adds the host-injected posting coordinator command/receipt API and fail-closed envelope validation; does not claim a production transaction adapter.
- [KY Gantt package consumer audit M21](GANTT_PACKAGE_CONSUMER_AUDIT_M21.md) — confines legacy local task-store symbols and compatibility barrel dependencies to an explicit package-internal allowlist; preserves downstream compatibility pending a verified migration window.


## Restaurant spatial layout

- [Restaurant layout builder architecture](capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_ARCHITECTURE.md) — shared editor foundation, restaurant spatial ownership, assets, backgrounds, import/export, 2D runtime and optional 3D/vision boundaries.
- [Restaurant layout builder roadmap M0](migrations/fnb/RESTAURANT_LAYOUT_BUILDER_ROADMAP_M0.md) — documentation baseline and gated delivery plan from existing-code audit through 2D authoring, customer selection, digital twin, optional AI and 3D.

- [Restaurant layout builder repository audit M1](capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_AUDIT_M1.md) — actual shared-core/editor/Restaurant source findings, Dashboard-builder correction, and gates for the first Restaurant spatial-domain contract.

- [Project plugin adapter M2.18](PROJECT_PLUGIN_ADAPTER_M2_18.md) — introduces a compiled read-only Project portfolio plugin using the existing plugin lifecycle and contribution registrars.
- [KY Gantt legacy task-store extraction M22](GANTT_LEGACY_STATE_DECOMPOSITION_M22.md) — isolates the in-memory compatibility task store behind a forwarding facade without treating local undo/activity as durable host schedule state.

- [KY Gantt host-owned schedule activity contract M23](GANTT_HOST_ACTIVITY_CONTRACT_M23.md) — separates authoritative host activity reads from local in-memory recent-edit state and defines explicit unavailable/scope/immutability behavior.

- [Project host composition M2.19](PROJECT_HOST_COMPOSITION_M2_19.md) — adds an opt-in domain-plugin pack factory for authenticated Project portfolio context, preserving host-owned session lifecycle and optional selection.
- [KY Gantt host-owned schedule activity UI M24](GANTT_ACTIVITY_UI_MIGRATION_M24.md) — adds a project-scoped public activity panel with explicit loading/unavailable/error/empty states and stable host event identity; does not use local edit history as audit data.

- [Restaurant layout editor extension M11](capabilities/fnb/RESTAURANT_LAYOUT_EDITOR_EXTENSION_M11.md) — Restaurant-owned renderers and a millimetre-aware wrapper over the shared 2D editor canvas.
- [Restaurant layout palette M12](capabilities/fnb/RESTAURANT_LAYOUT_PALETTE_M12.md) — extension-owned component catalog, touch-friendly palette and semantic table/seat identity-safe placement drafts.
- [Restaurant layout inspector and commands M13a](capabilities/fnb/RESTAURANT_LAYOUT_INSPECTOR_COMMANDS_M13.md) — defines typed inspector fields, semantic command boundaries, table identity safeguards, validation layers and undo/redo ownership.
- [Restaurant layout inspector UI M13b](capabilities/fnb/RESTAURANT_LAYOUT_INSPECTOR_COMMANDS_M13.md) — responsive inspector content, validated millimetre geometry fields, typed host patch and read-only table semantics.

- [Native SQLite integration verification M18](MOBILE_SQLITE_NATIVE_INTEGRATION_M18.md) — adds generated-host Android/iOS simulator integration coverage for sqflite plugin registration, transaction rollback and adapter close/reopen; explicitly limits what simulator evidence proves.
\n- [Restaurant Spatial Validation M13d](capabilities/fnb/RESTAURANT_SPATIAL_VALIDATION_M13D.md) — stable validation findings, severity, physical-policy configuration and geometry limitations.\n
- [Commerce POS durable snapshot backend readiness M24](COMMERCE_POS_STORAGE_BACKEND_READINESS_M24.md) — evaluates existing Sembast, SQLite, ObjectBox and Hive evidence; selects no production backend until POS durability, encryption and mobile-device gates are proven.
- [Project authorized read adapter M2.20](PROJECT_AUTHORIZED_READ_ADAPTER_M2_20.md) — decorates host Project queries with per-request Alhambra Identity authorization and fail-closed behavior.

- [KY Gantt host activity contract validation M25](GANTT_ACTIVITY_CONTRACT_VALIDATION_M25.md) — validates host activity page size, event identity, summary presence, and newest-first ordering without silently repairing host data.
- [KY Gantt host activity pagination M26](GANTT_HOST_ACTIVITY_PAGINATION_M26.md) — adds optional opaque-cursor paging, per-page and cross-page validation, and an append/retry/refresh activity UI while preserving legacy single-page readers.
- [KY Gantt activity pagination consistency and host conformance M27](GANTT_ACTIVITY_PAGINATION_CONFORMANCE_M27.md) — formalizes snapshot-consistent versus best-effort feeds, cursor expiry and authorization-change behavior, plus reusable host adapter conformance checks.
\n- [Restaurant Spatial Validation M13d](capabilities/fnb/RESTAURANT_SPATIAL_VALIDATION_M13D.md) — stable validation findings, severity, physical-policy configuration and geometry limitations.\n

- [Commerce POS Sembast snapshot adapter M25](COMMERCE_POS_SEMBAST_SNAPSHOT_ADAPTER_M25.md) — extracts an engine-neutral snapshot-store port and adds an optional transactional Sembast adapter with file-backed VM recovery tests; encryption and mobile activation remain gated.


- [Project tenant-safe read contract M2.21](PROJECT_TENANT_SAFE_READ_CONTRACT_M2_21.md) — adds tenant/workspace identity to portfolio projections and rejects missing or cross-scope rows in the authorized adapter; host query filtering remains mandatory.
- [Commerce POS outbox encryption design M26](COMMERCE_POS_OUTBOX_ENCRYPTION_DESIGN_M26.md) — confirms that current Sembast and SecureStore pieces do not encrypt snapshots, defines the authenticated-envelope boundary, failure behavior and production activation gates.
- [Dashboard preference sqflite conformance M19](DASHBOARD_PREFERENCE_SQFLITE_CONFORMANCE_M19.md) — runs the existing transactional dashboard preference store against the optional sqflite adapter, covering file reopen, compare-and-set conflicts, scope isolation and codec migration without duplicating storage logic.


- [Restaurant accessible editing and arrangement M13e](capabilities/fnb/RESTAURANT_LAYOUT_ACCESSIBLE_ARRANGEMENT_M13E.md) — reuses shared editor arrange, snapping, multi-selection and keyboard behavior while defining Restaurant millimetre and accessibility boundaries.

- [Commerce POS cryptography dependency evaluation M27](COMMERCE_POS_CRYPTO_DEPENDENCY_EVALUATION_M27.md) — compares Dart/Flutter candidates, records unresolved security blockers and keeps encrypted persistence gated until exact-version and platform evidence is available.

- [Restaurant layout asset metadata M14a](capabilities/fnb/RESTAURANT_LAYOUT_ASSET_METADATA_M14A.md) — shared, pure-Dart versioned asset identity and metadata, with host-owned binary storage and authorization boundaries.

- [Restaurant shape and furniture catalog M14b](capabilities/fnb/RESTAURANT_LAYOUT_SHAPES_FURNITURE_M14B.md) — normalized vector shape contracts and Restaurant furniture presets.

- [Restaurant layout image/vector import policy M14c](capabilities/fnb/RESTAURANT_LAYOUT_IMAGE_VECTOR_IMPORT_M14C.md) — trusted inspection policy, bounded image/SVG imports and immutable preview rendition contracts.

- [Restaurant layout asset preview integration M14d](capabilities/fnb/RESTAURANT_LAYOUT_ASSET_PREVIEW_M14D.md) — host-injected immutable asset preview resolution, bounded cache lifecycle and Flutter loading/error presentation.
- [Project read-adapter conformance M2.22](PROJECT_READ_ADAPTER_CONFORMANCE_M2_22.md) — adds a reusable black-box host contract suite for tenant/workspace isolation, project identity and missing-record behavior, with explicit security evidence limits.

- [Restaurant layout image and background contracts M14e](capabilities/fnb/RESTAURANT_LAYOUT_IMAGE_BACKGROUND_M14E.md) — immutable image placement, crop/fit/opacity/transforms and solid/gradient/pattern/image backgrounds, with synchronous-rendering boundaries.
- [KY Gantt host activity-reader integration audit M29](GANTT_HOST_ACTIVITY_READER_INTEGRATION_M29.md) — records the repository inventory, confirms that production activity persistence/query adapters are not yet present in-tree, and documents optional plugin-host injection plus the production acceptance checklist.

- [Dashboard preference native integration M20](DASHBOARD_PREFERENCE_NATIVE_INTEGRATION_M20.md) — verifies the existing dashboard preference store against native sqflite on Android/iOS emulators and simulators.
- [Dashboard preference process restart recovery M21](DASHBOARD_PREFERENCE_PROCESS_RESTART_M21.md) — externally terminates and relaunches the native integration app to verify committed preference recovery across distinct processes.
- [Dashboard preference interrupted-write recovery M22](DASHBOARD_PREFERENCE_INTERRUPTED_WRITE_M22.md) — injects a failure after a successful native SQL mutation and verifies transaction rollback, reopen integrity and subsequent writes.
- [Dashboard preference independent writers M23](DASHBOARD_PREFERENCE_CONCURRENT_WRITERS_M23.md) — tests concurrent create/update compare-and-set across distinct SQLite connections, with explicit FFI/native evidence boundaries and M22 CI diagnostics.
- [Dashboard preference SQLite contention M24](DASHBOARD_PREFERENCE_SQLITE_CONTENTION_M24.md) — verifies busy/locked writes fail visibly without unsafe automatic retries, preserve committed state, and can be deliberately retried after contention clears.
- [sqflite adapter error recovery M25](SQFLITE_ADAPTER_ERROR_RECOVERY_M25.md) — verifies queued reads continue after SQL/transaction failures, rollback preserves committed rows, and the adapter remains reusable across close/open.
- [sqflite initialization and migration failure recovery M26](SQFLITE_INITIALIZATION_RECOVERY_M26.md) — verifies failed initial schema creation and upgrades roll back cleanly and can be retried on the same adapter instance.
- [sqflite connection lifecycle race safety M27](SQFLITE_CONNECTION_LIFECYCLE_RACES_M27.md) — verifies overlapping open/close/reopen requests remain serialized and leave a usable, predictable adapter state.
- [sqflite close failure recovery M28](SQFLITE_CLOSE_FAILURE_RECOVERY_M28.md) — verifies a failed close preserves a still-open handle, queued operations remain usable, and a later close/open cycle retains committed data.
- [sqflite ambiguous close outcome recovery M29](SQFLITE_AMBIGUOUS_CLOSE_RECOVERY_M29.md) — verifies a close that releases the connection but reports an error leaves operations safely rejected until a serialized reopen restores access.
- [sqflite lifecycle stress and recovery M30](SQFLITE_LIFECYCLE_STRESS_M30.md) — repeats both live-handle and ambiguous-close failure paths, verifies queued operation ordering and checks committed data after each recovery.
- [Native sqflite lifecycle stress M31](MOBILE_SQLITE_NATIVE_LIFECYCLE_STRESS_M31.md) — repeats queued write/close/reopen/read cycles on the actual Android/iOS sqflite plugin and verifies committed rows after each cycle.
- [Commerce POS native AES-GCM feasibility M28](COMMERCE_POS_NATIVE_AES_GCM_FEASIBILITY_M28.md) — source-inspects the Flutter native AES-GCM wrapper, documents its fallback/channel-policy behavior and keeps all POS production encryption providers gated.
- [Project production query readiness M2.23](PROJECT_PRODUCTION_QUERY_READINESS_M2_23.md) — records the verified demo/query boundary and production acceptance gates for tenant-safe host persistence, pagination, authorization ordering and integration evidence.

- [Project SQLite query adapter M2.24](PROJECT_SQLITE_QUERY_ADAPTER_M2_24.md) — adds an optional Project portfolio adapter over the shared database contract, with tenant/workspace predicates in SQL and host-owned database lifecycle.
- [KY Gantt Project activity source audit M30](../modules/project/ky_gantt/Docs/GANTT_PROJECT_ACTIVITY_SOURCE_AUDIT_M30.md) — verifies the available Project/Scrumboard activity sources, rejects adapting process-local board history as production schedule audit, and defines the host-side persistence, authorization, cursor and retention gates before a real adapter.
- [Commerce POS native AES-GCM architecture feasibility M29](COMMERCE_POS_NATIVE_AES_GCM_ARCHITECTURE_M29.md) — defines an optional Android/iOS native provider boundary, separates opaque platform key references from the legacy SecureStore password resolver, and records fail-closed implementation gates.

- [Commerce POS native key provisioning M30](COMMERCE_POS_NATIVE_KEY_PROVISIONING_M30.md) — defines authoritative new-store proof, crash-safe bootstrap/key provisioning, restore/key-loss handling and fail-closed production activation gates; no native crypto implementation or key operation is approved.
- [Project schedule write-path audit M31](PROJECT_SCHEDULE_WRITE_PATH_AUDIT_M31.md) — traces legacy Project and Construction schedule mutations, distinguishes portfolio snapshot storage from schedule persistence, and defines the ownership and transaction gates before a production Gantt adapter.

- [Layout archive streaming import M15c](capabilities/tools/LAYOUT_ARCHIVE_STREAMING_IMPORT_M15C.md) — verifies the pinned archive stream APIs and defines bounded source/sink, mandatory ZIP preflight, incremental digest verification, cancellation and cleanup gates.

- [Layout archive seekable preflight M15d](capabilities/tools/LAYOUT_ARCHIVE_SEEKABLE_PREFLIGHT_M15D.md) — adds caller-owned random-access source preflight while preserving ZIP32 checks and the in-memory decoder.

- [Layout archive bounded synchronous staging M15e](capabilities/tools/LAYOUT_ARCHIVE_SYNC_STAGING_M15E.md) — records the pinned archive API's synchronous output limitation and gates a bounded worker/isolate staging implementation, incremental digest verification and rollback semantics.

- [Layout archive seekable decoder input M15f](capabilities/tools/LAYOUT_ARCHIVE_INPUT_STREAM_M15F.md) — adapts the caller-owned random-access source to the pinned archive decoder without copying the compressed archive; preserves preflight and source ownership.

- [Commerce POS platform-neutral crypto contract M31](COMMERCE_POS_CRYPTO_CONTRACT_M31.md) — adds the pure-Dart AEAD/key-reference API boundary, exact AES-256-GCM parameter contract and fail-closed provider requirements; no native cipher or key provisioning is implemented.

- [Project schedule ownership decision M32](PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md) — reserves generic executable schedules for a distinct optional capability, keeps Project Management focused on portfolio/governance, preserves Construction schedule ownership, and keeps Gantt host-adapted and storage-neutral.


- [Project Schedule domain design M33](PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md) — defines the future generic schedule aggregate, civil-date and progress semantics, multi-edge dependency graph, revision/idempotency commands, host authorization boundary, Gantt projection gap and non-destructive legacy migration gates.
- [Commerce POS outbox bootstrap contract M32](COMMERCE_POS_BOOTSTRAP_CONTRACT_M32.md) — defines atomic inspect-and-reserve, durable journal/CAS, single-use host authorization and recovery requirements; no concrete backend or key provisioning is implemented.

- [Commerce POS Sembast bootstrap journal M33](COMMERCE_POS_SEMBAST_BOOTSTRAP_JOURNAL_M33.md) — adds a transaction-backed, scope-partitioned journal store with revision CAS and explicit single-process/durability limits; does not implement new-store detection or key authorization.



- [Kitchen accessibility and text scaling M20](architecture/fnb/FNB_KITCHEN_ACCESSIBILITY_M20.md) — preserves 48×48 handoff checklist touch targets and merges visible step text with checkbox semantics.

- [F&B Core/UI package separation M2](architecture/fnb/FNB_CORE_UI_PACKAGE_SEPARATION_M2.md) — defines pure-Dart shared domain and Flutter UI package roles, compatibility-facade migration, atomic/composite component boundaries and source-movement acceptance gates.
- [F&B Restaurant and Kitchen source/dependency inventory M1](architecture/fnb/FNB_RESTAURANT_KITCHEN_SOURCE_INVENTORY_M1.md) — inventories current package dependencies and public APIs, distinguishes atomic from composite candidates, and gates domain/UI extraction on import, consumer and persistence compatibility evidence.

- [F&B pure-Dart domain extraction M3](architecture/fnb/FNB_PURE_DART_DOMAIN_EXTRACTION_M3.md) — creates the first Flutter-free shared F&B domain package for dietary vocabulary and preserves the existing core compatibility import path.

- [F&B shared UI alignment M4](architecture/fnb/FNB_SHARED_UI_EXTRACTION_M4.md) — reuses canonical `AH*` design-system primitives, preserves deprecated F&B compatibility adapters and defers a duplicate vertical UI package.

- [F&B Alhambra UI consumer audit M5](architecture/fnb/FNB_ALHAMBRA_UI_CONSUMER_AUDIT_M5.md) — traces global `AH*` primitives against Restaurant/Kitchen components, migrates verified one-to-one wrappers and records capability-specific UI that remains local.

- [F&B status and metric primitive alignment M6](architecture/fnb/FNB_STATUS_METRIC_PRIMITIVE_ALIGNMENT_M6.md) — composes Restaurant service status with the global `AHStatusPill` while preserving Restaurant-owned status mapping and documenting why other metric/status widgets remain capability-specific.
- [F&B Kitchen AH primitive alignment M7](architecture/fnb/FNB_KITCHEN_AH_PRIMITIVE_ALIGNMENT_M7.md) — migrates Kitchen status badges/pills and metric chips to canonical `AH*` primitives while retaining Kitchen-owned status mapping and workflow semantics.

- [Commerce POS bootstrap evidence policy M34](architecture/commerce/COMMERCE_POS_BOOTSTRAP_EVIDENCE_M34.md) — adds a pure-Dart fail-closed evidence inventory classifier; new-store classification requires complete all-absent evidence under an attested atomic host boundary, while concrete locking and one-use authorization remain unimplemented.

- [Project source detachment and provenance M2.28](PROJECT_SOURCE_DETACHMENT_PROVENANCE_M2_28.md) — traces the explicit source-detachment commit and preserves the historical implementation provenance without restoring duplicate packages.

- [Commerce POS bootstrap reservation evidence gate M35](architecture/commerce/COMMERCE_POS_BOOTSTRAP_RESERVATION_EVIDENCE_GATE_M35.md) — requires complete all-absent evidence and exact journal/authorization identity before a reservation result can be constructed; records why the current host/storage graph cannot yet provide a real atomic coordinator.

- [Native sqflite app lifecycle resume M32](MOBILE_SQLITE_APP_LIFECYCLE_RESUME_M32.md) — verifies the retained native SQLite connection remains usable after Flutter inactive/paused/resumed lifecycle notifications, while explicitly distinguishing test-binding dispatch from OS backgrounding and suspension.

- [Android native SQLite background and foreground M33](MOBILE_SQLITE_ANDROID_BACKGROUND_FOREGROUND_M33.md) — exercises a real Android emulator task background/foreground transition while retaining an open native SQLite connection; explicitly does not claim iOS OS-driven lifecycle coverage.

- [F&B Kitchen real-time synchronization and durable reconciliation M31](architecture/fnb/FNB_KITCHEN_REALTIME_SYNCHRONIZATION_M31.md) — defines reconnect-first subscription, ordered durable replay, cursor expiry recovery, bounded notification coalescing and the boundary between realtime hints and authoritative reconciliation.
- [F&B Kitchen durable action reconciliation lifecycle M30](architecture/fnb/FNB_KITCHEN_DURABLE_ACTION_RECONCILIATION_LIFECYCLE_M30.md) — separates in-flight command tracking from pending authoritative-read reconciliation, preserving station-scoped recovery without blocking unrelated tickets.
- [F&B Kitchen durable transition conflict recovery M29](architecture/fnb/FNB_KITCHEN_DURABLE_TRANSITION_CONFLICT_RECOVERY_M29.md) — maps typed durable outcomes to actionable operator feedback, refreshes stale state without replaying old commands, and treats unavailable/transport failures as uncertain commits.
- [F&B Kitchen per-ticket action concurrency M28](architecture/fnb/FNB_KITCHEN_PER_TICKET_ACTION_CONCURRENCY_M28.md) — allows independent durable actions on different tickets while suppressing duplicate in-flight actions for the same ticket and preserving optimistic concurrency at the durable boundary.
- [F&B Kitchen ticket lifecycle integration M27](architecture/fnb/FNB_KITCHEN_TICKET_LIFECYCLE_INTEGRATION_M27.md) — adds a controller-level regression for queued → firing → plating → ready → verified handoff → served, including active-queue closure, action history and handoff audit assertions.


## F&B unified design system

- [F&B unified design-system extraction M14 — Billing empty-state readiness](capabilities/fnb/FNB_DESIGN_SYSTEM_EXTRACTION_M14.md) — records the Billing package-boundary blocker and the evidence-backed path to reuse existing AHSectionSurface and AHIconBadge without creating a duplicate empty-state component.

- [Source graph diagnostics M2c](architecture/SOURCE_GRAPH_DIAGNOSTICS_M2C.md) — ensures graph and inventory artifacts are attempted even when the required boundary checker fails; records observed baseline drift without suppressing it.

- [F&B Kitchen real-time synchronization cursor reporting M31](architecture/fnb/FNB_KITCHEN_REALTIME_SYNCHRONIZATION_CURSOR_REPORTING_M31.md) — fixes stale cursor reporting after durable event replay and expired-cursor snapshot recovery.

- [F&B Kitchen synchronization lifecycle hardening M32](architecture/fnb/FNB_KITCHEN_SYNCHRONIZATION_LIFECYCLE_HARDENING_M32.md) — keeps durable sync scope-wide and serializes reconnect/disposal lifecycle transitions.
- [F&B Kitchen transport recovery and health visibility M33](architecture/fnb/FNB_KITCHEN_TRANSPORT_RECOVERY_HEALTH_M33.md) — distinguishes disconnected/reconnecting from synchronization/live, deduplicates concurrent reconnect requests, and keeps retry scheduling host-owned.
- [F&B Kitchen serialized sync session lifecycle M34](architecture/fnb/FNB_KITCHEN_SERIALIZED_SESSION_LIFECYCLE_M34.md) — queues start/stop/reconnect/dispose transitions, immediately fences disposal and prevents recovery from restarting after stop.

- [F&B Kitchen cross-instance synchronization coordination M35](architecture/fnb/FNB_KITCHEN_CROSS_INSTANCE_COORDINATION_M35.md)

- [Durable scope lease coordination M36](architecture/DURABLE_SCOPE_LEASE_COORDINATION_M36.md) — adds a reusable pure-Dart lease coordinator and fencing contract over an atomic backend port; production store adapters remain host-owned and require verified backend contracts.
- [Generic Cache composition and consumer evidence M27](architecture/CACHE_COMPOSITION_CONSUMER_EVIDENCE_M27.md) — classifies import-only versus cache-symbol source candidates, records the current host composition audit and preserves the no-migration decision until a real consumer is found.
- [Commerce POS host persistence integration readiness M37](architecture/commerce/COMMERCE_POS_HOST_PERSISTENCE_READINESS_M37.md) — verifies the app/adapter dependency boundary, classifies current Sembast VM evidence and defines the host, mobile, encryption, recovery and bootstrap acceptance gates.

- [Android SQLite interrupted transaction process kill M35](MOBILE_SQLITE_ANDROID_INTERRUPTED_TRANSACTION_KILL_M35.md) — force-stops the Android emulator app after a mutation executes inside an uncommitted native transaction, then verifies only prior committed data survives a fresh process launch.

- [Android SQLite recovery integrity verification M36](MOBILE_SQLITE_ANDROID_RECOVERY_INTEGRITY_M36.md) — runs SQLite `PRAGMA integrity_check` before and after a post-recovery committed write in the fresh process following M35's interrupted-transaction kill scenario.


- [Android SQLite repeated process-kill recovery M37](MOBILE_SQLITE_ANDROID_REPEATED_RECOVERY_M37.md) — repeats three Android emulator force-stop cycles during uncommitted native transactions, checking committed-row recovery and SQLite integrity after every relaunch.
- [Commerce POS storage presence contract M36](architecture/commerce/COMMERCE_POS_STORAGE_PRESENCE_CONTRACT_M36.md) — introduces an additive absent/present/unknown snapshot inspection port; legacy adapters remain compatible but cannot assert absence through the new API.
- [Commerce POS Sembast presence-aware adapter M38](architecture/commerce/COMMERCE_POS_SEMBAST_PRESENCE_ADAPTER_M38.md) — implements absent/present/unknown inspection in the optional Sembast snapshot adapter and tests empty, readable and unreadable record states without weakening bootstrap evidence gates.

- [Commerce POS bootstrap evidence bridge M39](architecture/commerce/COMMERCE_POS_BOOTSTRAP_EVIDENCE_BRIDGE_M39.md) — maps Sembast snapshot presence into the existing M34 outbox-records evidence category while preserving unknown states and explicitly withholding any whole-store atomicity claim.
- [Android SQLite background process termination M34](MOBILE_SQLITE_ANDROID_BACKGROUND_PROCESS_RESTART_M34.md) — commits native SQLite data, backgrounds and force-stops the Android emulator app, then verifies committed-row recovery from a fresh process without clearing app data.

- [Commerce POS host evidence-source contract M40](architecture/commerce/COMMERCE_POS_HOST_EVIDENCE_SOURCE_CONTRACT_M40.md) — defines scoped per-category host readers and a sequential fail-closed collector that preserves unknown states and can never attest atomicity or authorize a new store.
