# Supply Chain Inventory Lot Lifecycle and Reservation Contracts (M18)

## Status

Pure-Dart command contracts and validation. This milestone does not implement
durable storage, stock mutation, transaction orchestration or a production
adapter.

## Reuse and ownership

- Reuses the existing `packages/alhambra_supply_chain_inventory_domain`
  package established before this milestone; no parallel package is created.
- Reuses `InventoryQuantity`, `InventoryLotSnapshot`,
  `InventoryLotStatus` and the existing read port.
- Product remains the product identity owner.
- Supply Chain Inventory owns receipts, lots, stock, reservations, movements
  and lot food-safety lifecycle.
- F&B Production remains a consumer; its FEFO planner is advisory.
- The trusted host resolves scope, authorization, persistence, transaction,
  audit and outbox composition.

## Added contracts

- `InventoryLotReceiptCommand`: idempotent receiving request tied to a source
  receipt, canonical product, warehouse, unit and supplier/expiry metadata.
- `InventoryLotStatusChangeCommand`: idempotent, expected-revision lifecycle
  transition request. The backend owns legal transition policy and evidence.
- `InventoryLotReservationCommand`: idempotent product/warehouse/unit demand
  with an explicit FEFO policy and request instant.
- `InventoryLotReservation` / `InventoryLotAllocation`: authoritative
  reservation result with immutable lot allocations, lot revisions and exact
  quantity reconciliation.
- `InventoryLotReservationReleaseCommand`: idempotent request to release the
  still-unconsumed reservation balance.
- `InventoryLotCommandPort`: host-injected command boundary.

## Safety invariants

1. No command carries tenant or principal identity as authority. The adapter
   binds trusted scope and authorizes each operation.
2. Same idempotency key plus same canonical payload returns the original
   result; same key with a different payload is rejected.
3. Status transitions compare expected revision and reject illegal transitions.
   A recalled or quarantined lot must not be newly reserved after the status
   transition commits.
4. Reservation eligibility is revalidated in the same transaction as stock
   reservation. Concurrent requests cannot reserve the same available units.
5. Reservation allocation quantities use exact coefficient/scale arithmetic;
   allocations must sum exactly to the committed reservation quantity.
6. Release cannot free already consumed or wasted quantities.
7. Stock/lot changes, audit and outbox records commit atomically. Event delivery
   is at-least-once and consumers deduplicate by stable event ID.
8. FEFO ordering and expiry policy are applied by the Inventory authority.
   Best-before remains advisory unless an explicit owning policy says otherwise.

## Deliberately not implemented

- A transition state machine or regulatory evidence policy.
- SQL/SQLite/PostgreSQL schema, repositories or migration.
- Locking, serializable transactions, optimistic concurrency persistence or
  concurrent reservation implementation.
- Stock movement posting, receipt procurement workflow or supplier master.
- Disposition/genealogy persistence and recall impact projections.
- Outbox storage, publisher, retries or consumer.
- F&B adapter, UI, plugin packaging or host authorization integration.

The port is a contract, not proof of durable or atomic behavior. Those guarantees
must be demonstrated by the concrete Inventory service and integration tests.

## Next sequence

- M19: durable Inventory adapter/service implementation using the actual
  backend and transaction conventions; add idempotency, revision, concurrency,
  audit and outbox tests.
- M20: F&B production adapter and batch disposition/genealogy integration.
- M21: recall impact queries and host-owned operational workflows.

## Validation

The added tests exercise constructor validation and exact reservation
reconciliation. Run formatter, analyzer and package tests in the owning Dart
workspace before merge. No database or cross-process guarantees are claimed.
