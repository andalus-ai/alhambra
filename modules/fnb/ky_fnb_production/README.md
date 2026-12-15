# ky_fnb_production

Optional F&B recipe production planning and Inventory port contracts.

## Ownership

- ky_fnb_core owns canonical recipe and ingredient definitions.
- ky_fnb_production derives immutable, scaled ingredient demand and defines
  the host-facing Inventory command boundary.
- Commerce Inventory remains authoritative for warehouse stock, reservations,
  consumption, waste, reversals and stock movements.
- Production hosts own batch persistence, operator workflow, authorization,
  idempotency storage, transaction orchestration and outbox delivery.
- Kitchen remains responsible for order preparation tickets and station work.

## Production planning

FnbProductionBatchPlan.fromRecipe scales each recipe ingredient by
targetYieldQuantity / recipe.yieldQuantity. It preserves the recipe's
ingredient units exactly. It does not guess conversions between kg/g, L/ml,
pieces or package units. A future unit-of-measure capability must provide
versioned conversion rules and precision/rounding policy.

Every plan requires a batch ID, recipe revision, idempotency key and warehouse
reference. These are correlation and command inputs, not proof of access.
productId must resolve to a canonical Commerce Product. A legacy
inventoryItemId is preserved as a compatibility hint but is never used as a
substitute for product identity or trusted warehouse selection.

## Inventory commands

FnbProductionInventoryPort defines three explicit operations:

1. reserve: reserve the complete ingredient demand at one authorized
   warehouse; partial reservation must not be reported as full acceptance.
2. commitDisposition: after production, report actual used and wasted
   quantities separately against the reservation.
3. release: release an unused reservation with a reason.

Concrete adapters must atomically deduplicate idempotency keys, reject
same-key/different-payload replays, validate stock and reservation limits,
and commit stock mutations with an outbox record in one transaction. The
current Inventory UI-oriented callback services are not a production adapter
and must not be called as though they provide these guarantees.

## Deliberate exclusions

No Inventory database dependency, stock ledger, unit conversion engine,
warehouse selector, production UI, batch persistence or Kitchen ticket
implementation is included. Hosts compose the package only when they need
recipe production planning.
