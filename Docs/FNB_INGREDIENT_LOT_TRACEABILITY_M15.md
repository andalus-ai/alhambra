# F&B Ingredient Lot Traceability and Food Safety (M15)

## Goal
Add production-side lot allocation and genealogy contracts while preserving Commerce Inventory as the only stock/lot authority.

## Existing ownership audit
- Commerce Inventory currently exposes product/warehouse stock snapshots and movement models, but the inspected models do not provide a canonical lot, expiry, quarantine or recall domain contract.
- F&B must not extend its own stock ledger to fill that gap. The optional port in this milestone is a seam for a future canonical Inventory-owned lot capability.
- Recipe/production batch plans remain in `ky_fnb_production`; recipe identity and ingredient references remain in `ky_fnb_core`.

## Included
- `FnbIngredientLot`: Inventory-provided lot snapshot with product, warehouse, unit, available quantity, receipt time, optional expiry/best-before and lifecycle status.
- `FnbLotAllocationPlan.fefo`: deterministic FEFO proposal, all-or-nothing on insufficient stock.
- `FnbProductionLotTraceabilityPort`: optional host boundary for listing lots, atomic lot reservation and used/wasted disposition genealogy.
- Tests for FEFO ordering, expiry/status exclusions, product/warehouse/unit scoping, insufficient stock and invalid snapshots.

## FEFO rules
- Only released, positive-availability lots matching product, warehouse and exact unit are eligible.
- A lot whose hard `expiryAt` is at or before the planning instant is excluded.
- Earliest hard expiry first; expiry-less lots last; ties break by receipt timestamp then lot ID.
- `bestBeforeAt` is quality guidance and is not silently promoted to hard expiry.
- The planner is not authoritative. Inventory must revalidate all facts and reserve atomically in the ledger transaction.

## Genealogy and recall
Concrete adapters should persist the production batch ID, recipe revision, product ID, lot ID, warehouse, reservation, allocated/used/wasted quantities, unit and timestamps. This enables forward queries (which batches used this lot?) and backward queries (which lots were used by this batch?). Recall/quarantine must be enforced by Inventory and host workflows; F&B must not mutate sales or send customer notifications.

## Deferred
- Canonical Inventory lot master and persistence schema.
- Receiving and supplier packaging workflows.
- Quarantine/release/recall/disposal command implementation.
- Allergen/contamination evidence and regulatory retention policies.
- Downstream order/customer impact orchestration and notifications.
- UI and durable integration tests against a real Inventory adapter.

## Validation
Run `dart format lib test`, `flutter analyze` and `flutter test` from `modules/fnb/ky_fnb_production`. These commands have not been run in this remote GitHub-edit workflow.