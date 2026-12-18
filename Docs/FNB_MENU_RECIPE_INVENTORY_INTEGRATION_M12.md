# F&B Menu, Recipe and Inventory Integration (M12)

## Status and intent

M12 clarifies the identity links between the existing F&B menu/recipe models and
Commerce Product plus Inventory. It is an additive compatibility milestone:
existing F&B IDs and serialized records remain valid, and no new catalog,
stock ledger, recipe engine, persistence adapter or UI is introduced.

## Findings

- `ky_fnb_core` already owns `FnbMenu`, `FnbMenuItem`, `FnbRecipe`,
  `FnbRecipeIngredient` and readiness/production projections.
- Commerce Product owns canonical sellable product identity.
- Inventory owns warehouse-scoped stock records. An `InventoryItem` links a
  product to a warehouse; a product can therefore have multiple stock rows.
- The F&B model's existing `inventoryItemId` is retained as a legacy,
  location-specific reference. It must not be mistaken for a global product ID.

## M12 contract changes

- `FnbMenuItem.productId` optionally references the canonical Commerce Product
  ID. The F&B menu item ID remains its own stable presentation identity.
- `FnbRecipeIngredient.productId` optionally references the canonical
  Commerce Product ID used to resolve ingredient stock.
- `FnbRecipeIngredient.inventoryItemId` remains source-compatible and is
  documented as a legacy/location-specific InventoryItem reference.
- Hosts should prefer `productId` and resolve the appropriate warehouse stock
  row from trusted fulfillment/production context.
- Product names, prices, category, SKU, stock quantities and warehouse
  availability are read from their owning Commerce/Inventory services; F&B
  copies only the minimum snapshot needed for an operational view.

## Ownership and flow

1. Commerce Product is the source of truth for sellable product identity.
2. F&B Menu adds meal-service presentation, menu grouping, dietary context,
   availability and preparation routing.
3. F&B Recipe expresses ingredient product requirements, quantity, unit,
   yield and production instructions.
4. Inventory resolves product requirements against the selected warehouse,
   tracks reservations/consumption/waste and commits stock movements.
5. Commerce Order remains the source of accepted sale lines. Kitchen prepares
   accepted order revisions; it does not create sales or mutate stock itself.

## Safety invariants

- IDs are references, not authorization. The host resolves tenant, venue,
  warehouse and principal scope from trusted context.
- Ingredient demand is not a reservation or stock movement.
- Recipe yield scaling and unit conversion must be explicit and validated by
  the host/Inventory adapter; do not assume units are interchangeable.
- Stock reservation, consumption, waste and reversal require explicit
  idempotent Inventory commands and authoritative outcomes.
- Recipe/menu cost is an operational projection. Finance remains authoritative
  for financial records and accounting.
- Missing or ambiguous product links must surface as unresolved readiness;
  never silently match by display name, SKU text or array position.
- Product deletion/retirement must not erase historical recipe, order or
  kitchen snapshots.

## Deferred

M12 does not implement Inventory commands, recipe scaling, unit conversion,
warehouse selection, ingredient reservation, consumption, waste, costing
synchronization, UI or transport. Those require a dedicated Inventory-owned
port/adapter and explicit transaction/outbox design in a subsequent milestone.

## Validation

The model change is additive and covered by core model tests. Package formatter,
analyzer and test execution must be run in the Flutter workspace before merge;
GitHub CI results are reported separately and must not be inferred from PR
creation.
