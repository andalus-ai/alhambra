# Commerce Module Instructions

These instructions refine the repository-wide `/AGENTS.md` for
`modules/commerce/`. They do not weaken the neutral Alhambra architecture or
security rules.

## Current state

This directory is a legacy application module tree, not a set of independent
Alhambra plugins. Most screens and route registrations still depend on the
legacy `ky_core` feature API and application-wide state providers.

Before changing a capability, read:
- [Commerce ownership and consolidation M1](../../Docs/architecture/COMMERCE_OWNERSHIP_CONSOLIDATION_M1.md)
- [Commerce source and dependency audit M2](../../Docs/architecture/commerce/COMMERCE_SOURCE_DEPENDENCY_AUDIT_M2.md)
- [Commerce Catalog provider boundary M3](../../Docs/architecture/commerce/COMMERCE_CATALOG_PROVIDER_BOUNDARY_M3.md)
- [Commerce Catalog legacy integration M4](../../Docs/architecture/commerce/COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md)
- [Commerce Catalog host authorization audit M5](../../Docs/architecture/commerce/COMMERCE_CATALOG_HOST_AUTHORIZATION_M5.md)
- [Commerce module inventory](README.md)
- [Commerce plugin boundaries](../../Docs/COMMERCE_PLUGIN_BOUNDARIES.md)
- [Plugin developer guide](../../Docs/PLUGIN_DEVELOPER_GUIDE.md)
- [Supply Chain Inventory backend readiness M19](../../Docs/SUPPLY_CHAIN_INVENTORY_BACKEND_READINESS_M19.md)

## Ownership rules

- Product owns product master data and product management presentation.
- Catalog owns published catalog presentation/query behavior and consumes Product.
- Cart owns cart-line state; Checkout orchestrates; Order owns commercial order
  presentation/lifecycle.
- POS composes these capabilities and owns terminal-specific experience only.
- Payment execution belongs to `modules/payment`; accounting, Money, billing and
  cash management belong to Finance; identity/customer master, Inventory,
  fulfillment and hardware integrations remain with their canonical owners or
  optional adapters. Commerce orchestrates through public contracts only.
- Inventory currently located here is transitional. Do not expand its domain
  ownership; plan its extraction to the Supply Chain extension.
- The nested `ky_cashier/` package is a legacy standalone application, not an
  Alhambra plugin.

## Inventory migration guardrails

- The current `modules/commerce/inventory/states/` Riverpod providers are
  in-memory/demo state, not durable persistence.
- `InventoryStockMutationApplication.apply` invokes independent callbacks;
  it is not a transaction and must not be used for lot reservations, recall,
  or any operation requiring atomic stock + movement + audit + outbox writes.
- Do not add lot, expiry, quarantine, recall or genealogy fields to legacy
  `InventoryItem` or `InventoryMovement` as a substitute for canonical
  Supply Chain Inventory ownership.
- Do not dual-write legacy providers and the canonical Inventory backend.
- Use `alhambra_supply_chain_inventory_domain` public contracts and inject
  trusted host-owned ports/services. Never treat DTO identifiers as tenant or
  warehouse authorization.
- Select a concrete persistence adapter only after verifying its transaction,
  concurrency, offline and multi-writer semantics. An available local adapter
  is not automatically suitable for server-authoritative reservations.
- Keep legacy UI projections as compatibility consumers until all references,
  authorization, host composition and persistence migration tests pass.

## Hardware ownership

- Treat `hardware/` as a legacy POS-facing tree, not a reusable package.
- Read [Hardware module ownership M1b](../../Docs/HARDWARE_MODULE_CONSOLIDATION_M1B.md) and [hardware module instructions](../hardware/AGENTS.md) before changing hardware files.
- Reuse the host-injected contracts in `examples/commerce_pos_hardware_plugin/`; do not duplicate them under Commerce.
- Keep device drivers optional and host-owned. Do not move Product, Receipt, Payment or HRIS approval ownership into a generic hardware capability.
- Preserve old import paths until consumer, route, provider and persisted-settings compatibility checks pass.

## Plugin extraction rules

- Use stable reverse-DNS plugin IDs and versioned capability contracts.
- Register host UI through Alhambra `PluginContext`; do not make a plugin own
  the host router, app shell or service locator.
- Keep plugin-facing contracts independent of `ky_core`, GoRouter,
  Riverpod providers, persistence entities and backend repositories.
- Inject ports for reads and commands. Do not create duplicate domain models
  or a second source of truth to make a screen portable.
- Declare required versus optional capabilities explicitly.
- Capability negotiation and UI visibility are not authorization.
- Plugins are compiled trusted Dart code selected by the host. Do not design
  around arbitrary downloaded Dart execution or claim sandbox isolation.
- Activation must be bounded; partial registration must be cleaned up on
  failure; deactivation must dispose plugin-owned resources idempotently.

## Consolidation safety

- Search all imports, exports, route registrations, generated files and tests
  before renaming or removing a file.
- When exact duplicate files exist, keep one canonical implementation and
  temporarily preserve old import paths with deprecated forwarding exports.
- Do not delete legacy route paths until deep links and navigation consumers
  are covered by compatibility tests.
- Avoid bulk moves. Extract one vertical slice at a time and keep each slice
  independently analyzable/testable.
- Do not change product behavior while only changing ownership boundaries.
- When a pure-Dart capability package owns a domain contract, production
  Commerce consumers should import its public package barrel directly. Keep
  legacy forwarding exports only for documented compatibility and tests; do
  not create new production dependencies on the facade paths.

## Required verification

For every extracted slice:
1. `dart format --output=none --set-exit-if-changed .`
2. `flutter analyze` and `flutter test` in the owning package.
3. Plugin conformance tests for metadata, activation, failure rollback,
   duplicate activation, deactivation and owner-scoped cleanup.
4. A host composition test proving the plugin works without legacy
   `ky_core` feature registration.
5. Reference/route compatibility checks for retained legacy imports.

Report commands as passed, failed, not run or blocked. Do not claim validation
when checks were not executed.


## Supply Chain Inventory persistence decision (M20)

- Read [Supply Chain Inventory persistence decision M20](../../Docs/SUPPLY_CHAIN_INVENTORY_PERSISTENCE_DECISION_M20.md) before adding a concrete Inventory persistence adapter.
- Do not designate the current `alhambra_data_sqlite` FFI adapter as universal: its documented support is Dart VM/desktop/server, not Android, iOS or Web.
- Use `ky_kitchen_sqlite` only as a reference for transaction composition, idempotency, audit, outbox, migration and concurrency tests. Do not copy its domain schema or ticket models.
- A local SQLite adapter is eligible only for a host/deployment profile whose single-file/local transaction and concurrency requirements match its guarantees. It is not the authority for server-authoritative multi-device stock mutations.
- For multi-device/server-authoritative Inventory, select and verify the actual server database, isolation level, trusted tenant/warehouse authorization, audit and outbox integration before implementation.
- Keep database drivers and schemas out of `alhambra_supply_chain_inventory_domain`. Do not add a generic transaction framework solely to mask backend-specific semantics.
- First adapter vertical slice is receipt + lot creation + idempotency + audit + outbox in one transaction. Require independent-connection or real server concurrency tests and restart/recovery tests before calling it durable.


## Inventory local persistence adapter selection (M21)

- Read [Supply Chain Inventory mobile storage readiness M21](../../Docs/SUPPLY_CHAIN_INVENTORY_MOBILE_STORAGE_READINESS_M21.md) and the M20 persistence decision before implementing storage.
- Reuse `alhambra_data.Database` and `DatabaseTransaction` as the shared engine-neutral persistence boundary where sufficient. Do not create a second database abstraction.
- A future Inventory persistence package may depend on the shared data contract, but must not depend directly on Flutter, `sqflite`, `sqlite3`, Riverpod or legacy Commerce state.
- Host composition selects `alhambra_data_sqflite` for Android/iOS local storage or `alhambra_data_sqlite` for its documented Dart VM/desktop/server targets. Neither is a Web adapter.
- The presence of an Android/iOS integration workflow is not proof that its native lanes passed. Require recorded Android and iOS results plus host-specific migration, restart, lifecycle and competing-writer tests.
- Local SQLite is not the authority for cross-device concurrent stock mutations. Use a server-authoritative transaction boundary for shared warehouse stock.
- Before schema work, define trusted host context, idempotency replay/fingerprint, Inventory audit and outbox contracts, receipt identity and reservation concurrency rules.


## Inventory stock movement integration (M27)

- Canonical unreserved lot stock changes use
  `InventoryStockMovementService` and the public Supply Chain Inventory
  application/domain contracts; do not add new stock mutation logic to
  `InventoryStockMutationApplication` or legacy providers.
- Legacy Commerce movement screens are projections/compatibility surfaces.
  Migrate their command handlers to host-composed Inventory services before
  enabling durable writes; never dual-write.
- Issue, waste, disposal and adjustments require a source reference, reason,
  exact quantity and current lot revision. Host policy authorizes each command.
- Do not model reserved order/production fulfillment as an unreserved issue.
  Reservation consumption requires allocation-aware reconciliation in the
  owning Inventory transaction.
- Transfers require a paired source/destination operation; do not emulate them
  as two independent adjustments.
