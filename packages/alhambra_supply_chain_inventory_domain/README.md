# Alhambra Supply Chain Inventory Domain

Pure Dart contracts for the Supply Chain Inventory capability. This package
establishes the canonical public vocabulary for lot snapshots, exact
quantities, lot queries and host-injected lot reads and mutations.

## Ownership

- Product owns product identity and SKU metadata.
- Supply Chain Inventory owns warehouses, stock, receipts, lots, reservations,
  movements and food-safety lifecycle.
- F&B Core owns recipe and ingredient definitions.
- F&B Production owns recipe scaling and production planning.
- The host owns trusted tenant/workspace/principal scope, authorization,
  persistence, transactions, outbox and service composition.

This package contains no Flutter, Riverpod, database, HTTP, plugin-runtime or
application dependencies. It does not own a database or execute stock
mutations.

## Quantity representation

`InventoryQuantity` stores a non-negative integer coefficient and a decimal
scale (0–9). For example, coefficient `1250` with scale `3` represents
`1.250`. Arithmetic is exact only when both scale and unit agree; conversion
between units belongs to an explicit, versioned product/Inventory policy.
Never use binary floating point as the authoritative stock quantity.

## Read contracts

`InventoryLotSnapshot` is an immutable, versioned read model. It distinguishes
hard expiry from advisory best-before, and derives available quantity from
on-hand minus reserved quantity.

`InventoryLotReadPort` is injected by the host. Its implementation must bind
to trusted scope outside caller-controlled query fields and enforce
authorization. It is read-only and does not reserve or mutate stock.

## Mutation contracts (M18)

`InventoryLotCommandPort` defines receipt, lifecycle transition, atomic lot
reservation and reservation release commands. Commands carry stable
idempotency keys; lifecycle transitions carry expected revisions. A committed
reservation returns the actual per-lot allocations and validates that their
exact decimal total equals the requested quantity.

The port contract requires implementations to:
- Resolve tenant/workspace/principal and warehouse scope from trusted host
  context, never from caller-controlled DTO fields.
- Authorize each read and mutation and fail closed when scope or policy is
  unavailable.
- Return the original outcome for an identical idempotent replay and reject
  reuse of a key with a different canonical payload.
- Revalidate lot status, expiry and available quantity inside the reservation
  transaction; never trust a client FEFO proposal.
- Prevent concurrent reservations from allocating the same units.
- Commit lot/stock effects, audit records and outbox events atomically.
- Reject stale revisions and illegal lifecycle transitions.
- Release only the unconsumed reservation balance.

These are requirements on concrete adapters/services, not guarantees supplied
by the interface. No database, repository, transaction manager, worker,
outbox publisher or in-memory fake is included in this package.

## Application contracts (M22)

The [M22 application contract decision](../../../Docs/SUPPLY_CHAIN_INVENTORY_APPLICATION_CONTRACTS_M22.md) defines the trusted host boundary, authorization handoff, idempotency and receipt identity, atomic audit/outbox requirements, reservation consistency and lifecycle evidence policy. These are implementation requirements, not guarantees provided by the domain interfaces.

## F&B integration

F&B's M15 `FnbIngredientLot` and FEFO planner remain compatibility-era
consumer contracts. M19 will add an adapter to this canonical read and
mutation API after the owning backend is available. Do not create another lot
master or stock ledger in F&B.

## Validation

From this directory:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```


## Receipt source identity

InventoryReceiptSource represents the upstream business source of a receipt:
- kind distinguishes purchase-order lines, supplier-delivery lines, stock-transfer lines, production-batch outputs, customer-return lines and opening balances.
- sourceId identifies the source aggregate/document.
- sourceLineId identifies the exact line/output within that aggregate.

The source is optional on the command for compatibility with older callers. New integrations should provide it. Supplier ID/reference remain descriptive supplier metadata and are not a substitute for typed source identity. Uniqueness is enforced by the receiving persistence adapter within tenant/workspace scope. Schema v2 adds nullable source columns and a partial unique index, preserving historical rows without inventing source IDs.

F&B production should use productionBatchOutput for finished output receipts only. Ingredient consumption and waste remain Inventory disposition operations, not receipt sources.


## Reservation contract

The domain exports exact-quantity FEFO reservation commands, immutable per-lot allocations and a reservation result with active/released state. Allocation quantities must reconcile exactly to the requested quantity. Concrete adapters must revalidate released status, hard expiry, matching unit/scale and available balance inside the reservation transaction; best-before is advisory. Partial reservation must never be returned.


## Stock movements

`InventoryStockMovementCommand` describes an exact-quantity, revision-checked
movement against one lot. `InventoryStockMovement` is an immutable ledger
entry with before/after quantities, source reference, reason and timestamps.
Commands are framework independent; host authorization and atomic persistence
belong to the application and adapter packages. Reserved-stock fulfillment is
a separate future command and must not be represented as an unreserved issue.
