# Alhambra Supply Chain Inventory Domain

Pure Dart contracts for the Supply Chain Inventory capability. This package
establishes the canonical public vocabulary for lot snapshots, exact
quantities, lot queries and host-injected lot reads.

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

## Lot reads

`InventoryLotSnapshot` is an immutable, versioned read model. It distinguishes
hard expiry from advisory best-before, and derives available quantity from
on-hand minus reserved quantity. A lot is eligible only when released, not
hard-expired at the requested instant, and has positive available quantity.

`InventoryLotReadPort` is injected by the host. Its implementation must bind
to trusted scope outside caller-controlled query fields and enforce
authorization. The port is read-only: it does not reserve or mutate stock.

## Lifecycle and mutation

The status vocabulary is a contract, not a transition engine. M17 does not
implement receiving, quarantine/release/recall/disposal commands, reservation,
ledger posting, persistence, concurrency control, audit or outbox. Those are
M18 backend/adapter responsibilities and must be atomic with stock effects.

## F&B integration

F&B's M15 `FnbIngredientLot` and FEFO planner remain compatibility-era
consumer contracts. M19 will add an adapter to this canonical read model and
Inventory mutation API after the owning backend is available. Do not create
another lot master or stock ledger in F&B.

## Validation

From this directory:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```
