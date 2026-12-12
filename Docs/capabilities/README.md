# Capability documentation map

This index organizes Alhambra documentation by capability and ownership.
Detailed files remain at their existing paths during the incremental
reorganization; use the capability landing pages as the first stop.

## Capability landing pages

- [Foundation and composition](foundation/README.md)
- [Plugin API and runtime](plugin-runtime/README.md)
- [UI, layouts, Home and Admin](ui/README.md)
- [Commerce and POS](commerce/README.md)
- [Project](project/README.md)
- [Gantt](gantt/README.md)
- [Identity, security and authorization](identity-security/README.md)
- [Platform adapters and SDK compatibility](platform-adapters/README.md)
- [Hardware and device integration](hardware/README.md)
- [Workspace, persistence and recovery](workspace-recovery/README.md)

## Foundation and application composition

- [Foundation architecture baseline](../FOUNDATION_ARCHITECTURE_BASELINE.md)
- [Modular product composition](../MODULAR_PRODUCT_COMPOSITION_M0.md)
- [Application host composition](../APPLICATION_HOST_COMPOSITION.md)
- [Package architecture guardrails](../PACKAGE_ARCHITECTURE_GUARDRAILS.md)
- [Component/module consolidation](../COMPONENT_MODULE_CONSOLIDATION.md)
- [Legacy component migration](../COMPONENT_PLUGIN_MIGRATION_M1.md)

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

- [UI package boundaries](../ALHAMBRA_UI_PACKAGE_BOUNDARIES.md)
- [Layout plugin extensibility](../LAYOUT_PLUGIN_EXTENSIBILITY.md)
- [Reusable Home/Admin shell composition M4](../REUSABLE_HOME_ADMIN_SHELL_COMPOSITION_M4.md)
- [Home experience M5](../HOME_EXPERIENCE_M5.md)
- [Admin experience M6](../ADMIN_EXPERIENCE_M6.md)
- [Home/Admin plugin host composition M8](../HOME_ADMIN_PLUGIN_HOST_COMPOSITION_M8.md)
- [Dashboard Tenun integration M2–M6](../TENUN_CHART_INTEGRATION_M2.md)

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

## Project and Gantt

- [Project module inventory M0](../PROJECT_MODULE_PLUGIN_INVENTORY_M0.md)
- [Project plugin contracts M1](../PROJECT_PLUGIN_CONTRACTS_M1.md)
- [Project domain consolidation M2](../PROJECT_DOMAIN_CONSOLIDATION_M2.md)
- [Project legacy model migration M2.1](../PROJECT_LEGACY_MODEL_MIGRATION_M2_1.md)
- [Project package public API M2.2](../PROJECT_PACKAGE_PUBLIC_API_M2_2.md)
- [Project storage port isolation M2.3](../PROJECT_STORAGE_PORT_ISOLATION_M2_3.md)
- [Project legacy extraction M2.4](../PROJECT_LEGACY_EXTRACTION_M2_4.md)
- [Project portfolio read boundaries M2.5–M2.6](../PROJECT_PORTFOLIO_READ_BOUNDARY_M2_5.md)
- [Gantt plugin boundary M0](../GANTT_PLUGIN_BOUNDARY_M0.md)
- [Gantt public API M1](../GANTT_PUBLIC_API_M1.md)
- [Gantt host decoupling M2](../GANTT_HOST_DECOUPLING_M2.md)
- [Gantt host snapshot lifecycle M5](../GANTT_HOST_SNAPSHOT_LIFECYCLE_M5.md)
- [Gantt command dispatch M6](../GANTT_HOST_COMMAND_DISPATCH_M6.md)
- [Gantt dashboard snapshot M7](../GANTT_DASHBOARD_HOST_SNAPSHOT_M7.md)
- [Gantt chart snapshot M8](../GANTT_CHART_HOST_SNAPSHOT_M8.md)
- [Gantt durable command operations M9](../GANTT_DURABLE_COMMAND_OPERATIONS_M9.md)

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
