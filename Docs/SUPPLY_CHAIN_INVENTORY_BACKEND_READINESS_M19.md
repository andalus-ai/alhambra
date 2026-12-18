# Supply Chain Inventory Backend Readiness and Migration Seam (M19)

## Decision

Do not implement durable lot operations inside the current legacy
`modules/commerce/inventory` state layer. The existing code is a presentation
and demonstration-oriented in-memory implementation, not a durable Inventory
backend or transaction boundary.

The canonical domain contracts live in
`packages/alhambra_supply_chain_inventory_domain`. The concrete Inventory
application service and persistence adapter remain to be selected and built
from the repository's actual host/storage conventions.

## Evidence from the current implementation

The following source files were inspected on 2026-12-15:

- `modules/commerce/inventory/states/inventory_item_provider.dart`
  initializes `InventoryItemsNotifier` with hard-coded sample records and
  exposes synchronous in-memory add/update/delete methods.
- `modules/commerce/inventory/states/inventory_movement_provider.dart`
  initializes sample movements and appends movements to an in-memory list.
- `modules/commerce/inventory/states/inventory_projection_provider.dart`
  derives stock and movement views from those providers.
- `modules/commerce/inventory/services/inventory_stock_mutation_service.dart`
  builds mutations as lists of item additions, quantity updates and movement
  records. IDs/references are derived from millisecond timestamps.
- `modules/commerce/inventory/services/inventory_stock_mutation_application_service.dart`
  applies those lists by invoking three independent callbacks in sequence.
  There is no transaction, rollback, idempotency record, revision check or
  durable outbox in this application path.
- `modules/commerce/inventory/models/inventory_item.dart` stores stock as an
  integer quantity without a unit or decimal scale.
- `modules/commerce/inventory/models/inventory_movement.dart` is a mutable
  JSON-oriented legacy movement record, not a lot-level ledger contract.

These findings establish that this path cannot safely implement lot receiving,
quarantine/release/recall, concurrent reservations or production genealogy.
They do not establish that every other storage subsystem in the repository is
unsuitable; a separate host/backend audit is still required.

## Ownership and dependency direction

- Product owns product identity and SKU metadata.
- Supply Chain Inventory owns canonical warehouse stock, receipts, lots,
  reservations, stock movements and lot food-safety lifecycle.
- F&B Core owns recipe/ingredient definitions.
- F&B Production owns production planning and batch workflow.
- The host owns trusted tenant/workspace/principal scope, authorization,
  persistence selection, transaction composition and outbox delivery.
- Legacy Commerce Inventory screens are migration consumers. They must not
  become a second source of truth or define the canonical lot model.

The pure-Dart domain package must remain independent of Flutter, Riverpod,
legacy UI models, database drivers and transport.

## Required backend discovery before implementation

The next implementation milestone must inspect and document:

1. The repository's supported persistence adapters and their transaction
   semantics (SQLite, file/local stores, remote APIs or other available hosts).
2. The host's tenant/workspace/principal context and warehouse authorization
   mechanism.
3. Existing repository, unit-of-work, optimistic concurrency and idempotency
   patterns that can be reused.
4. Existing audit and transactional outbox contracts, including event IDs,
   delivery guarantees and replay behavior.
5. Whether the target deployment needs offline-first writes, multi-device
   concurrency or server-authoritative reservation decisions.

Do not choose SQLite, Sembast, file storage or a remote transport merely because
an adapter exists. The selected backend must match the required transaction
and multi-writer guarantees.

## Concrete service contract requirements

The implementation must demonstrate:

- Receipt creation and lot creation are atomic and uniquely tied to a source
  receipt/receipt line.
- Lot status changes compare expected revisions and enforce an explicit
  transition policy with reason/evidence requirements where configured.
- Reservation re-reads eligible lots inside the transaction and allocates
  exact decimal quantities without double allocation.
- FEFO order is deterministic: expiry first, then receipt timestamp and stable
  lot ID; lots without hard expiry sort last. Product policy may override only
  through an explicit versioned policy.
- A recalled or quarantined lot cannot be reserved after its lifecycle update
  commits. Reservation and recall races serialize or fail safely.
- Idempotency keys are scoped to trusted tenant/operation context. Identical
  payload replays return the original result; different-payload reuse is
  rejected.
- Stock, lot, reservation, audit and outbox records commit in one transaction.
- Outbox publication is at-least-once; consumers deduplicate by stable event ID.
- Tenant/workspace isolation is enforced by the backend, not by caller-supplied
  IDs in domain DTOs.

## Migration strategy

1. Keep the existing legacy Inventory UI operational while new contracts are
   implemented behind a host-owned application service.
2. Add a compatibility read projection from canonical Inventory records to
   legacy `InventoryStockRecord` and report models. Do not dual-write.
3. Move one command family at a time: receiving, lifecycle, reservations,
   release/disposition, then movement/report projections.
4. Add contract and integration tests against the actual persistence adapter,
   including crash/restart and concurrent command scenarios.
5. Switch UI providers to injected ports only after host composition and
   authorization tests pass.
6. Retire demo in-memory providers and legacy mutation callbacks after all
   consumers have migrated and compatibility checks pass.

## M19 outcome

M19 is an evidence-backed readiness decision, not a backend implementation.
The current legacy path is explicitly rejected as the durable source of truth.
No new database, repository, fake transaction abstraction or parallel stock
ledger is introduced.

## Next milestone

M20 should audit the repository's actual persistence and host transaction
capabilities, then select one supported backend and implement the first
transactional vertical slice: receipt + lot creation + idempotency + audit +
outbox. FEFO reservation concurrency should follow once that transaction
foundation is proven.
