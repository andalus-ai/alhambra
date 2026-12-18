# Supply Chain Inventory Domain Foundation (M17)

## Goal

Establish the first canonical, framework-independent Supply Chain Inventory
package without moving or duplicating the legacy Commerce UI implementation.

Package: `packages/alhambra_supply_chain_inventory_domain`

## Reuse and ownership audit

- Commerce Product remains the canonical product identity owner.
- The legacy `modules/commerce/inventory/` tree is a transitional UI/application
  source and is not extended by this milestone.
- F&B Core continues to own recipe and ingredient definitions.
- F&B Production continues to own recipe scaling and production planning.
- M15's `FnbIngredientLot` and FEFO proposal remain existing consumer-side
  compatibility contracts until M19 adapter migration.
- The new package owns the Supply Chain Inventory lot read vocabulary and
  exact quantity representation; it owns no persistence or stock ledger.

## Included contracts

- `InventoryQuantity`: non-negative integer coefficient plus decimal scale;
  exact arithmetic requires matching scale.
- `InventoryLotStatus`: received, quarantined, released, recalled, depleted,
  disposed.
- `InventoryLotSnapshot`: immutable product/warehouse/lot snapshot with
  on-hand, reserved, derived available quantity, receipt timestamp, optional
  hard expiry and advisory best-before, supplier references and revision.
- `InventoryLotQuery`: product/warehouse/status/time filters and bounded
  cursor pagination.
- `InventoryLotPage` and `InventoryLotReadPort`: host-injected read boundary.

Trusted tenant/workspace scope is deliberately absent from caller query DTOs.
The host adapter must resolve scope and authorize every read. The interface
itself is not an authorization boundary.

## Important constraints

- No binary floating-point value is used for authoritative Inventory quantity.
- Unit conversion is not inferred. Different units/scales require an explicit
  versioned conversion policy before arithmetic.
- Best-before is advisory; hard expiry is the only expiry field used by the
  generic snapshot eligibility helper.
- Status vocabulary does not implement legal transitions.
- The read port does not reserve stock or mutate the ledger.
- No Flutter, Riverpod, database, HTTP or plugin-runtime dependency is added.

## Deferred to M18+

Receiving, lifecycle commands, atomic FEFO reservation, concurrency control,
idempotency, stock movements, audit, transactional outbox and persistence
belong in the owning Inventory service/adapter. F&B adapter migration and
production genealogy integration remain M19. Recall impact orchestration
remains M20.

## Validation

Tests are included for exact arithmetic, scale mismatch, lot eligibility,
expiry boundaries and invalid reservation quantities. This remote GitHub
editing workflow did not execute Dart formatter, analyzer or test commands;
CI evidence must be reviewed after the PR is opened.
