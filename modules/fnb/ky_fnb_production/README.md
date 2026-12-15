# ky_fnb_production

Optional F&B recipe production planning, unit conversion and Inventory port contracts.

## Ownership

- ky_fnb_core owns canonical recipe and ingredient definitions.
- ky_fnb_production derives immutable scaled demand and provides production-specific unit conversion contracts.
- Commerce Product owns canonical product identity; Commerce Inventory owns stock, reservations, consumption, waste and movements.
- Production hosts own persistence, operator workflow, authorization, idempotency, transaction orchestration and outbox delivery.
- Kitchen owns order preparation tickets and station work.

## Recipe units

FnbProductionBatchPlan preserves declared ingredient units until a host explicitly requests conversion through FnbUnitCatalog.
The catalog is immutable and versioned. Units declare physical dimensions and target precision. Conversion ratios use positive integers; only explicit same-dimension direct or reverse rules are allowed. Results include the catalog version and precision.

The conservative metric catalog includes mg/g/kg, ml/l and piece. It does not infer density, mass-volume conversions, package sizes, supplier packaging or count-to-weight conversions. These require explicit product/ingredient-specific configuration and separately versioned policy.

Unknown legacy free-text units remain unchanged until reviewed and mapped. The in-memory planner uses doubles; Inventory adapters must convert to the authoritative decimal/fixed-point representation before stock mutation. Display rounding is not ledger rounding.

## Inventory boundary

FnbProductionInventoryPort exposes reserve, commitDisposition and release. Concrete adapters must enforce trusted scope, idempotency, reservation limits and atomic stock/outbox commits. Recipe demand is not an inventory movement.

## Exclusions

No duplicate product catalog, stock ledger, Inventory database dependency, production UI, batch persistence or Kitchen ticket implementation is added.