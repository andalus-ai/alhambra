# F&B Supply Chain Inventory Handoff (M16)

## Status

Architecture and integration contract. This milestone deliberately adds no
Inventory domain implementation to the legacy `modules/commerce/inventory/`
tree.

## Why this milestone is contract-first

The M15 audit found that the current Commerce Inventory tree contains legacy
stock snapshots, stock items, movement models and UI/application services, but
does not expose a canonical lot, expiry, quarantine, recall or lot-reservation
domain API.

The Commerce ownership rules classify that Inventory tree as transitional and
explicitly direct its extraction to a Supply Chain extension. There is not yet
a dedicated Supply Chain package in the repository tree. Adding lot master
records or lifecycle commands under the legacy Commerce UI tree would therefore
deepen a boundary the repository already intends to retire.

M16 establishes the handoff contract so that the eventual Inventory owner can
implement lot tracking once, and F&B can consume it without acquiring stock
ownership.

## Canonical ownership

| Concern | Canonical owner |
|---|---|
| Sellable product identity, SKU and product metadata | Commerce Product |
| Stock balances, warehouses, receipts and stock movements | Supply Chain Inventory capability |
| Lot identity, supplier lot references, expiry and best-before metadata | Supply Chain Inventory capability |
| Quarantine, release, recall, disposal and stock eligibility | Supply Chain Inventory capability |
| Reservation, consumption, waste and reversal ledger effects | Supply Chain Inventory capability |
| Recipe and ingredient definitions | `ky_fnb_core` |
| Recipe scaling, unit policy and production batch planning | `ky_fnb_production` |
| Batch-to-lot usage references and production disposition intent | Production host through an Inventory-owned port |
| Tenant/workspace scope, authorization, persistence, transactions and outbox | Trusted application/backend host |

The F&B packages must not become the canonical source for product, warehouse,
lot, stock balance, reservation or movement records.

## Existing F&B contracts to preserve

M12–M15 introduced the following production-side contracts:

- `FnbRecipeIngredient.productId` references the canonical Product identity.
- `FnbProductionBatchPlan` derives ingredient demand from a recipe revision.
- `FnbUnitCatalog` applies explicit, versioned unit conversions; it does not
  infer density, packaging or mass/volume conversions.
- `FnbIngredientLot` is an Inventory-sourced read snapshot, not a lot entity
  owned or persisted by F&B.
- `FnbLotAllocationPlan.fefo` proposes deterministic allocation from a
  snapshot; it is not an authoritative reservation.
- `FnbProductionLotTraceabilityPort` is an optional host-injected boundary for
  listing lots, reserving lots and recording used/wasted disposition.

Do not fork these contracts in the legacy Inventory UI tree. When the future
Supply Chain package is established, assess whether the generic Inventory
contracts should be moved to that owner and retain compatibility forwarding
exports only after consumer and package-reference checks.

## Required Supply Chain Inventory capability

The future owner should expose framework-independent, versioned contracts for:

1. **Lot reads**
   - Filter by trusted scope, product, warehouse, status and eligibility instant.
   - Return lot ID, product ID, warehouse ID, canonical stock unit, available
     quantity, receipt time, optional hard expiry and advisory best-before.
   - Never accept tenant/workspace identity from an F&B DTO as authority.

2. **Receiving**
   - Create a lot from an authorized receipt and supplier reference.
   - Preserve source document/receipt identity and immutable receipt facts.
   - Make duplicate receipt delivery idempotent.

3. **Lifecycle**
   - Model receiving, quarantine, release, recall, depletion and disposal as
     explicit legal transitions.
   - Reject stale revisions and illegal transitions.
   - Quarantine and recall must immediately make stock ineligible for new
     reservations, subject to the same authoritative transaction boundary.

4. **Reservations**
   - Accept product, warehouse, unit, requested quantity, allocation policy,
     idempotency key and expected scope from the trusted host boundary.
   - Revalidate lot status, expiry policy and available quantity inside the
     stock transaction.
   - Prevent concurrent reservations from allocating the same available units.
   - Return the actual lot allocations and durable reservation identity.
   - Reject same-key/different-payload replays.

5. **Disposition and genealogy**
   - Record used, wasted and released quantities against a reservation, batch
     ID and recipe revision.
   - Preserve product, lot, warehouse, unit and quantity on each line.
   - Support forward lookup from lot to affected production batches and backward
     lookup from batch to consumed lots.
   - Require disposition totals to reconcile with the reservation under the
     Inventory unit/precision policy.

6. **Audit and integration**
   - Commit stock effects, lifecycle changes, audit records and outbox events
     atomically.
   - Publish versioned events with stable event IDs and aggregate revisions.
   - Keep customer/order notification and recall-response orchestration outside
     the Inventory ledger; the host coordinates affected capabilities.

## Food-safety policy boundaries

- A hard expiry is a reservation eligibility constraint when configured by the
  owning policy. A best-before date is advisory unless an explicit product,
  jurisdiction or operator policy promotes it.
- Do not hard-code regulatory retention periods or jurisdiction-specific
  disposal rules in generic F&B planning code.
- Allergen, contamination, temperature and inspection evidence need their own
  typed, provenance-bearing records. A free-text lot note is not sufficient
  evidence for compliance workflows.
- A recall is not merely a display status. It must block new allocation at the
  authoritative Inventory boundary and provide traceability for impact analysis.
- A client-side FEFO proposal is never a guarantee of stock availability.
  Inventory must revalidate and reserve atomically.

## Integration sequence

### M16 — this document
Freeze the owner boundary and acceptance contract. Keep F&B's current optional
port and FEFO planner as a consumer seam. Do not add a second ledger.

### M17 — Supply Chain Inventory foundation
Create or designate the Supply Chain-owned package and establish its public
product/warehouse/stock/lot identity contracts. Audit and map existing legacy
Inventory consumers before moving implementation.

### M18 — durable lot lifecycle and reservation
Implement receiving, lifecycle transitions, atomic FEFO reservation, movement
posting, idempotency, optimistic concurrency and transactional outbox in the
owning backend/adapter. Add concurrency and replay tests.

### M19 — F&B production adapter
Implement the host adapter from `FnbProductionLotTraceabilityPort` to the
canonical Supply Chain Inventory API. Verify trusted scope propagation,
authorization, decimal/fixed-point conversion, reservation reconciliation and
disposition idempotency.

### M20 — recall impact and operational workflows
Add forward/backward genealogy queries, recall impact projections and host-owned
response orchestration. Add operational UI only as a contribution over the
canonical APIs.

These are sequencing recommendations, not claims that the Supply Chain
package or backend currently exists.

## Acceptance criteria before implementation is called production-ready

- One canonical lot and stock ledger owner; no F&B or legacy UI-owned duplicate.
- Tenant/workspace scope resolved by the host and enforced server-side.
- Atomic reservation under concurrent requests.
- Idempotent receipt, reservation, disposition and lifecycle commands.
- Same idempotency key with a different canonical payload is rejected.
- Stock, lot status, audit and outbox changes commit atomically.
- Quarantine/recall races cannot result in a new successful reservation after
  the authoritative status transition commits.
- Quantity precision is explicit and compatible with Inventory's ledger type;
  binary floating point is not the authoritative stock representation.
- Forward lot-to-batch and backward batch-to-lot genealogy are queryable.
- Migration preserves legacy stock balances, movement history, IDs and
  persisted formats; no destructive cutover without verified reconciliation.
- Package tests, adapter integration tests and host authorization tests pass.

## Explicitly out of scope for M16

- Adding lot fields to legacy `InventoryItem` or `InventoryMovement`.
- Adding lot UI/providers under `modules/commerce/inventory/`.
- Creating a parallel F&B stock or lot repository.
- Choosing a database schema or persistence technology before the Supply Chain
  owner and backend transaction conventions are established.
- Regulatory claims, automated customer notifications or automatic order
  cancellation.
- Treating an FEFO proposal as a reservation or stock commitment.

## Validation

This is a documentation-only milestone. Repository package tests are not
applicable to the new contract document. The implementation and acceptance
checks above remain pending their owning Supply Chain milestones.
