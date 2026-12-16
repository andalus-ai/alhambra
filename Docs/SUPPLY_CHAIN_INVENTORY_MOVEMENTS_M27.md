# Supply Chain Inventory stock movements — M27

## Scope

M27 introduces one canonical, append-only lot movement ledger for unreserved
physical stock changes. It reuses Inventory lot balances, the shared database,
trusted execution scope, idempotency, audit and outbox contracts.

## Movement types

- `issue`: outbound fulfillment/consumption of available, released stock.
- `waste`: write-off of available stock with a traceable waste reference.
- `disposal`: write-off of available stock; a fully emptied lot becomes disposed.
- `adjustmentIncrease`: positive correction with source/evidence reference.
- `adjustmentDecrease`: negative correction limited to available quantity.

All commands require exact coefficient/scale quantity, expected lot revision,
reason code and source reference. Every movement is authorized by host policy.
A request cannot consume stock already reserved for an order or production run.

## Atomicity

Within one transaction the adapter rechecks tenant/workspace, warehouse,
revision, status, scale and available balance; updates on-hand and lifecycle
status; appends the movement ledger row; and persists idempotency, audit and
outbox records. Same-key/same-fingerprint replay returns the original movement;
changed payload conflicts. Corrections are new compensating movements.

## Zero balance and migration

Schema v4 permits zero on-hand quantity while preserving
`0 <= reserved <= onHand`. When on-hand reaches zero with no reservation
balance, disposal movements set `disposed`; other outbound movements set
`depleted`. The v3-to-v4 lot-table rebuild is transactional and preserves
existing rows.

## Boundaries

- Reserved-stock consumption, partial reservation fulfillment and reservation
  reconciliation are not implemented; use a future allocation-aware command.
- Transfers between warehouses require a paired source/destination transaction
  and are not represented as a single-lot adjustment.
- Evidence/reference verification is host policy, not string presence.
- No second ledger in Commerce or Finance; legacy movement UIs are projections
  to be migrated to this canonical contract.
- Outbox delivery is not implemented by this adapter.
