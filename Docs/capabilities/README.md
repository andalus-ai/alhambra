# Capability documentation map

This index organizes Alhambra documentation by capability and ownership. The evidence-backed [capability relationship graph](../architecture/CAPABILITY_RELATIONSHIPS_M2.json) complements the documentation map with machine-readable provider, consumer and composition relationships. Use the [discovery CLI](../../scripts/architecture/discover_capabilities.py) to search the canonical package and module registries, and see the [M3 product composition profiles](../architecture/PRODUCT_COMPOSITION_PROFILES_M3.json) for evidence-backed planning examples. Detailed milestone records remain at their existing paths during the incremental reorganization; use the capability landing pages as the first stop.

- [Capability documentation contract template](CAPABILITY_DOCUMENTATION_TEMPLATE.md) — reusable guidance for documenting ownership, core/UI layers, atomic and composite components, dependencies, host composition, platform support, tests, compatibility and lifecycle. Apply proportionately; do not force every legacy module into a migration.

- [Foundation, UI and plugin package ownership M5](FOUNDATION_UI_PLUGIN_PACKAGE_MAP_M5.md) — source-backed package map and dependency boundaries for foundation, presentation and plugin host/runtime.

## Capability landing pages

- [Foundation and composition](foundation/README.md)
- [Deployment profiles M1](foundation/DEPLOYMENT_PROFILES_M1.md)
- [Plugin API and runtime](plugin-runtime/README.md)
- [UI, layouts, Home and Admin](ui/README.md)
- [Dashboard](dashboard/README.md)
- [Commerce and POS](commerce/README.md)
- [Project](project/README.md)
- [Project Schedule](project-schedule/README.md) — reserved capability; source extraction recovery and implementation gates.
- [Gantt](gantt/README.md)
- [Finance and Accounting](finance/README.md)
- [Identity, security and authorization](identity-security/README.md)
- [Platform adapters and SDK compatibility](platform-adapters/README.md)
- [Hardware and device integration](hardware/README.md)
- [Workspace, persistence and recovery](workspace-recovery/README.md)

## Supply Chain Inventory

- [Backend readiness and migration seam M19](../SUPPLY_CHAIN_INVENTORY_BACKEND_READINESS_M19.md)
- [Persistence and transaction decision M20](../SUPPLY_CHAIN_INVENTORY_PERSISTENCE_DECISION_M20.md)
- [Mobile storage readiness M21](../SUPPLY_CHAIN_INVENTORY_MOBILE_STORAGE_READINESS_M21.md)
- [Application contracts M22](../SUPPLY_CHAIN_INVENTORY_APPLICATION_CONTRACTS_M22.md)
- [Transactional receiving implementation M23](../SUPPLY_CHAIN_INVENTORY_RECEIVING_M23.md)
- [Typed receipt source identity M24](../SUPPLY_CHAIN_INVENTORY_SOURCE_IDENTITY_M24.md)
- [Reservation and concurrency M25](../SUPPLY_CHAIN_INVENTORY_RESERVATIONS_M25.md)
- [Lot lifecycle and quality release M26](../SUPPLY_CHAIN_INVENTORY_LIFECYCLE_M26.md)
- [Stock movements M27](../SUPPLY_CHAIN_INVENTORY_MOVEMENTS_M27.md)
- [Reservation fulfillment contract M28](../SUPPLY_CHAIN_INVENTORY_FULFILLMENT_M28.md)
- [SQLite reservation fulfillment M29](../SUPPLY_CHAIN_INVENTORY_FULFILLMENT_M29.md)
- [Reservation fulfilled-state projection M30](../SUPPLY_CHAIN_INVENTORY_FULFILLED_STATE_M30.md)

- [Lot lifecycle and reservation contracts M18](../FNB_SUPPLY_CHAIN_INVENTORY_LIFECYCLE_M18.md)
- [Supply Chain Inventory domain package](../../packages/alhambra_supply_chain_inventory_domain/README.md)

## Food & Beverage

- [F&B capability family guide](../../modules/fnb/README.md)
- [F&B module consolidation baseline M0](../FNB_MODULE_CONSOLIDATION_M0.md)
- [F&B source and reuse audit M1](../FNB_MODULE_CONSOLIDATION_M1.md)
- [F&B Kitchen scoped ticket query M8](../FNB_KITCHEN_SCOPED_TICKET_QUERY_M8.md)
- [F&B unified design-system extraction M14 — Billing empty-state readiness](fnb/FNB_DESIGN_SYSTEM_EXTRACTION_M14.md) — confirms reuse of existing neutral surface/icon primitives and records why Billing package readiness and consumer tracing must precede migration.

## Mobility and Passenger

- [Mobility capability family](mobility/README.md)
- [Passenger/Mobility extraction audit M0](../architecture/MOBILITY_PASSENGER_EXTRACTION_M0.md)

## Passenger localization

- [Passenger localization M10 — ride discovery and history catalog expansion](../architecture/ALHAMBRA_LOCALIZATION_M10_RIDE_DISCOVERY_HISTORY.md)
- [Passenger localization M11 — ride discovery and history UI migration](../architecture/ALHAMBRA_LOCALIZATION_M11_RIDE_DISCOVERY_HISTORY_UI.md)
- [Passenger localization M12 — booking confirmation and fare breakdown](../architecture/ALHAMBRA_LOCALIZATION_M12_BOOKING_FARE_BREAKDOWN.md)
- [Passenger localization M13 — booking interaction and validation copy](../architecture/ALHAMBRA_LOCALIZATION_M13_BOOKING_INTERACTIONS.md)
- [Passenger localization M14 — driver matching and live ride monitoring](../architecture/ALHAMBRA_LOCALIZATION_M14_DRIVER_MATCHING_MONITORING.md)
- [Passenger localization M15 — ride completion and passenger feedback](../architecture/ALHAMBRA_LOCALIZATION_M15_RIDE_COMPLETION_FEEDBACK.md)
- [Passenger ride cancellation lifecycle M16](../architecture/ALHAMBRA_LOCALIZATION_M16_RIDE_CANCELLATION.md)

## Finance and Accounting

- [Finance capability family guide](../../modules/finance/README.md)
- [Accounting core domain contract M2-B](../ACCOUNTING_CORE_DOMAIN_CONTRACT_M2B.md)
- [Finance module inventory and consolidation baseline M0](../FINANCE_MODULE_CONSOLIDATION_M0.md)

## Foundation and application composition

- [Deployment profile foundation M1](foundation/DEPLOYMENT_PROFILES_M1.md) — pure-Dart profile registry, resolver, capability preflight and host ownership boundaries.

- [Foundation architecture baseline](../FOUNDATION_ARCHITECTURE_BASELINE.md)
- [Modular product composition](../MODULAR_PRODUCT_COMPOSITION_M0.md)
- [Application host composition](../APPLICATION_HOST_COMPOSITION.md)
- [Package architecture guardrails](../PACKAGE_ARCHITECTURE_GUARDRAILS.md)
- [Component/module consolidation](../COMPONENT_MODULE_CONSOLIDATION.md)
- [Legacy component migration](../COMPONENT_PLUGIN_MIGRATION_M1.md)

## Networking and realtime infrastructure

- [Realtime protocol foundation RT-01](../architecture/REALTIME_PROTOCOL_CONTRACT_RT01.md)
- [Realtime server subscription recovery contract RT-09](../architecture/REALTIME_SERVER_SUBSCRIPTION_CONTRACT_RT09.md)
- [Realtime backend conformance harness RT-10](../architecture/REALTIME_BACKEND_CONFORMANCE_RT10.md) — shared test-support entrypoint for backend sequence, replay, retention and tenant-isolation verification.

The canonical implementation owner is `packages/alhambra_network`; platform transports and downstream backend adapters remain independently selectable.

## Plugin API, runtime and lifecycle

- [Plugin developer guide](../PLUGIN_DEVELOPER_GUIDE.md)
- [Plugin bundle composition](../PLUGIN_BUNDLE_COMPOSITION.md)
- [Plugin packaging and discovery](../PLUGIN_PACKAGING_AND_DISCOVERY_CONFORMANCE.md)
- [Plugin capability negotiation](../PLUGIN_CAPABILITY_NEGOTIATION.md)
- [Dynamic capability activation](../DYNAMIC_CAPABILITY_ACTIVATION.md)
- [Plugin startup capability gate](../PLUGIN_STARTUP_CAPABILITY_GATE.md)
- [Plugin lifecycle checkpoints](../PLUGIN_LIFECYCLE_CHECKPOINTS.md)
- [Plugin host readiness and health](../PLUGIN_HOST_READINESS_AND_HEALTH.md)
- [Plugin-driven navigation M9](../PLUGIN_DRIVEN_NAVIGATION_M9.md)
- [Adaptive plugin navigation M10](../ADAPTIVE_PLUGIN_NAVIGATION_PRESENTATION_M10.md)
- [Plugin shell-region activation M7](../PLUGIN_SHELL_REGION_ACTIVATION_M7.md)

## UI, layouts, Home and Admin

- [Shared layout builder foundation audit M0](../architecture/LAYOUT_BUILDER_FOUNDATION_AUDIT_M0.md) — ownership and migration boundaries for shared geometry/editor mechanics with independent POS, Dashboard and Restaurant extensions.
- [Shared layout contracts M1](../architecture/LAYOUT_BUILDER_CONTRACTS_M1.md) — proposed versioned document, node, geometry, extension, renderer and command contracts.
- [Layout builder consumer and compatibility audit M2](../architecture/LAYOUT_BUILDER_CONSUMER_AUDIT_M2.md) — full duplicate-tree comparison, adjacent consumer inventory, package blockers and extraction safety gate.
- [Shared layout architecture and package ownership M3](../architecture/LAYOUT_BUILDER_ARCHITECTURE_M3.md) — target core/editor/domain-extension boundaries, dependency direction and staged compatibility migration.

- [UI package boundaries](../ALHAMBRA_UI_PACKAGE_BOUNDARIES.md)
- [Layout plugin extensibility](../LAYOUT_PLUGIN_EXTENSIBILITY.md)
- [Reusable Home/Admin shell composition M4](../REUSABLE_HOME_ADMIN_SHELL_COMPOSITION_M4.md)
- [Home experience M5](../HOME_EXPERIENCE_M5.md)
- [Admin experience M6](../ADMIN_EXPERIENCE_M6.md)
- [Home/Admin plugin host composition M8](../HOME_ADMIN_PLUGIN_HOST_COMPOSITION_M8.md)
- [Reusable dashboard presentation M9](../REUSABLE_DASHBOARD_PRESENTATION_M9.md)
- [Tenun chart integration](../TENUN_CHART_INTEGRATION_M2.md)

## Commerce and POS

- [Commerce capability boundaries](../COMMERCE_PLUGIN_BOUNDARIES.md)
- [Commerce plugin contracts M2](../COMMERCE_PLUGIN_CONTRACTS_M2.md)
- [Commerce Catalog host integration M3](../COMMERCE_PLUGIN_HOST_INTEGRATION_M3.md)
- [Commerce Catalog legacy integration M4](../COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md)
- [Commerce Ordering plugin M5](../COMMERCE_ORDERING_PLUGIN_M5.md)
- [Commerce Ordering host integration M6](../COMMERCE_ORDERING_HOST_INTEGRATION_M6.md)
- [Checkout expiry guard M7](../COMMERCE_CHECKOUT_EXPIRY_GUARD_M7.md)
- [POS plugin boundary M8](../COMMERCE_POS_PLUGIN_M8.md)
- [POS legacy audit M9](../COMMERCE_POS_LEGACY_AUDIT_M9.md)
- [POS duplicate Catalog consolidation M10](../COMMERCE_CATALOG_DUPLICATE_CONSOLIDATION_M10.md)
- [POS outbox corruption safety M11](../COMMERCE_POS_OUTBOX_CORRUPTION_SAFETY_M11.md)
- [POS secure key injection M12](../COMMERCE_POS_SECURE_KEY_INJECTION_M12.md)
- [POS LocalDB migration readiness M13](../COMMERCE_POS_LOCALDB_MIGRATION_READINESS_M13.md)
- [POS outbox domain extraction M19](../COMMERCE_POS_OUTBOX_DOMAIN_EXTRACTION_M19.md)
- [POS outbox persisted contract M18](../COMMERCE_POS_OUTBOX_PERSISTED_CONTRACT_M18.md)

## Project, Gantt and Finance

Use the [Project capability index](project/README.md), [Gantt capability index](gantt/README.md) and [Finance capability index](finance/README.md) for ownership and composition guidance. The Project package-family overview is [modules/project](../../modules/project/README.md); the Finance package-family overview is [modules/finance](../../modules/finance/README.md).

## Identity, security and authorization

- [Identity authorization security](../IDENTITY_AUTHORIZATION_SECURITY.md)
- [Scoped revocation query architecture](../SCOPED_REVOCATION_QUERY_ARCHITECTURE.md)
- [Revocation scope ownership](../REVOCATION_SCOPE_OWNERSHIP.md)
- [Scoped replay authorization](../SCOPED_REVOCATION_REPLAY_AUTHORIZATION.md)
- [Scoped administrative operations](../SCOPED_REVOCATION_ADMIN_OPERATIONS.md)
- [Revocation audit outbox](../TRANSACTIONAL_REVOCATION_AUDIT_OUTBOX.md)
- [Plugin package integrity and trust](../PLUGIN_PACKAGE_INTEGRITY_AND_TRUST.md)

## Platform adapters and SDK compatibility

- [Flutter UI and adapter SDK compatibility](../FLUTTER_UI_SDK_COMPATIBILITY.md)
- [Flutter plugin native integration strategy](../FLUTTER_PLUGIN_INTEGRATION_TEST_STRATEGY.md)
- [Minimum Dart SDK compatibility](../MINIMUM_DART_SDK_COMPATIBILITY.md)
- [Package API compatibility governance](../PACKAGE_API_COMPATIBILITY_GOVERNANCE.md)
- [Recovery archive adapter conformance](../RECOVERY_ARCHIVE_ADAPTER_CONFORMANCE.md)

## Hardware and device integration

- [Hardware ownership and consolidation M1b](../HARDWARE_MODULE_CONSOLIDATION_M1B.md)
- [Hardware source trace M1c](../HARDWARE_SOURCE_TRACE_M1C.md)
- [Hardware module guide](../../modules/hardware/README.md)
- [POS mobile barcode scanner M2](hardware/POS_MOBILE_BARCODE_SCANNER_M2.md)

## Workspace, storage, installation and recovery

- [Composition persistence and recovery](../COMPOSITION_PERSISTENCE_AND_RECOVERY.md)
- [Composition schema compatibility](../COMPOSITION_SCHEMA_COMPATIBILITY.md)
- [Installation crash recovery](../INSTALLATION_CRASH_RECOVERY_CONFORMANCE.md)
- [Installation audit operations](../INSTALLATION_AUDIT_OPERATIONS_AND_MAINTENANCE.md)
- [Installation backup and disaster recovery](../INSTALLATION_BACKUP_VERIFICATION_AND_DISASTER_RECOVERY.md)
- [Recovery archive formats](../RECOVERY_ARCHIVE_FORMAT_MIGRATIONS.md)
- [Portable recovery archive packages](../RECOVERY_ARCHIVE_PACKAGES.md)
- [Recovery provenance and key governance](../RECOVERY_PROVENANCE_AND_KEY_GOVERNANCE.md)

## Contribution and engineering governance

- [Developer guidelines](../DEVELOPER_GUIDELINES.md)
- [Package API and compatibility governance](../PACKAGE_API_COMPATIBILITY_GOVERNANCE.md)
- [Documentation structure and ownership](../DOCUMENTATION_STRUCTURE.md)

## Localization and internationalization

- [M0 repository audit](../architecture/ALHAMBRA_LOCALIZATION_M0_REPOSITORY_AUDIT.md)
- [M1 shared localization foundation](../architecture/ALHAMBRA_LOCALIZATION_M1_SHARED_FOUNDATION.md)
- [M2 federated catalogs](../architecture/ALHAMBRA_LOCALIZATION_M2_FEDERATED_CATALOGS.md)
- [M3 host shell catalogs](../architecture/ALHAMBRA_LOCALIZATION_M3_HOST_SHELL.md)
- [M4 host preference and runtime switching](../architecture/ALHAMBRA_LOCALIZATION_M4_HOST_PREFERENCE.md)
- [M5 Passenger federated catalog migration](../architecture/ALHAMBRA_LOCALIZATION_M5_PASSENGER_FEDERATED_CATALOG.md)

- [M6 Passenger context-scoped localization migration](../architecture/ALHAMBRA_LOCALIZATION_M6_PASSENGER_CONTEXT_MIGRATION.md)

- [M7 Passenger locale ownership and compatibility retirement](../architecture/ALHAMBRA_LOCALIZATION_M7_PASSENGER_LOCALE_OWNERSHIP.md)
- [M8 Passenger focused localization validation](../architecture/ALHAMBRA_LOCALIZATION_M8_PASSENGER_VALIDATION.md)
- [M9 Passenger ARB validator hardening](../architecture/ALHAMBRA_LOCALIZATION_M9_VALIDATOR_HARDENING.md)
