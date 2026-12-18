# F&B Recipe Production and Inventory Operations (M13)

## Goal

Define an optional production-planning capability that converts a versioned
F&B recipe into ingredient demand and exposes an explicit boundary for
Inventory reservation and final stock disposition.

M13 is contract-first. It does not pretend that the current Inventory UI
mutation callbacks provide durable reservation or transaction semantics.

## Repository findings

- ky_fnb_core already owns FnbRecipe and FnbRecipeIngredient.
- Commerce Inventory has product/warehouse stock identity through
  InventoryItem.productId and InventoryItem.warehouseId, plus stock movement
  and adjustment models.
- Existing Inventory mutation application services update state through
  callbacks. The inspected code does not establish atomic reservation,
  idempotency, transactional outbox or a durable consumption/waste lifecycle.
- M13 therefore adds no competing Inventory model, stock ledger or direct
  dependency from F&B to Inventory implementation details.

## Package boundary

New optional package: modules/fnb/ky_fnb_production/.

Dependency direction:

    ky_fnb_production -> ky_fnb_core
    Host composition -> ky_fnb_production + Commerce Inventory adapter
    Commerce Inventory owns stock and movements

The package is optional and is not a dependency of Restaurant, Kitchen or
F&B Core.

## Recipe scaling

FnbProductionBatchPlan.fromRecipe calculates:

    scaled ingredient quantity = recipe ingredient quantity * target yield / recipe yield

- Recipe revision, target yield, batch ID, idempotency key and warehouse
  reference are captured on the plan.
- Ingredient units are preserved as declared. M13 performs no implicit
  conversion, rounding or package-size interpretation.
- Invalid, zero, negative or non-finite yields are rejected.
- Product identity is required for Inventory resolution. Legacy
  inventoryItemId is preserved only as a compatibility hint and cannot
  replace canonical product identity or trusted warehouse selection.
- Unresolved product references are exposed as plan readiness, not silently
  matched by ingredient name or SKU.

## Inventory boundary

FnbProductionInventoryPort exposes three explicit commands:

1. Reserve ingredient demand for a batch at a host-authorized warehouse.
2. Commit actual ingredient disposition, separating consumed and wasted
   quantities against the reservation.
3. Release an unused reservation with an explicit reason.

The host/Inventory adapter must:

- Resolve tenant, workspace, venue, principal and warehouse from trusted
  authenticated context. IDs supplied by a client are references only.
- Validate product, warehouse, stock, units, reservation ownership and
  available quantity against authoritative Inventory state.
- Enforce idempotency atomically and reject same-key/different-payload replays.
- Prevent consumption or waste from exceeding the active reservation.
- Persist stock changes and outbox records in the same transaction.
- Support retry-safe results and explicit conflict/insufficient-stock outcomes.
- Preserve audit trail and compensating reversal semantics; never delete or
  rewrite historical movements.

## Lifecycle separation

- Production planning is not a reservation.
- Reservation is not consumption.
- Consumption and waste are separate dispositions.
- Release is allowed only for an active reservation and is idempotent.
- Kitchen ticket completion does not itself authorize inventory consumption.
  The host coordinates production outcome and Inventory command.
- Finance remains authoritative for accounting and financial costing records.

## Deferred work

- Versioned unit-of-measure conversion and rounding policy.
- Durable Inventory reservation aggregate and transaction/outbox adapter.
- Production batch persistence, stage transitions, scheduling and operator
  assignment.
- Purchase/replenishment integration and supplier lot/expiry traceability.
- Waste reason taxonomy, approvals and reversal workflows.
- Kitchen/production UI and analytics.

These require dedicated follow-up milestones after Inventory transaction
guarantees are implemented and tested.

## Validation

Tests cover recipe scaling, preservation of ingredient units, missing product
references, invalid identifiers and non-finite yields. Run formatter,
analyzer and tests in the owning Flutter package and host integration tests
before merge. Pure planning tests do not prove Inventory durability.
