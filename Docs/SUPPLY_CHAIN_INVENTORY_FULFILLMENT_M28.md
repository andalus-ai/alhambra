# Supply Chain Inventory M28 — reservation fulfillment contract

## Purpose

Define the application boundary for fulfilling a reserved quantity from its
original lot allocations. Fulfillment is not an unreserved stock issue and
must not select arbitrary currently available stock.

## Contract

- A fulfillment command identifies one reservation, an exact coefficient/scale
  quantity, an occurrence timestamp, a reason and a source reference.
- The host authorizes fulfillment against the trusted execution scope.
- The transaction adapter must distribute fulfillment only across the
  reservation's original allocations, preserving allocation order.
- Partial fulfillment leaves the unconsumed remainder reserved.
- Complete fulfillment is explicit in the result; no silent over-fulfillment.
- Each consumed allocation must reduce both lot on-hand and reserved balances
  by the same exact quantity, increment the lot revision, and append a canonical
  `issue` stock movement.
- Fulfillment, movement rows, idempotency result, audit and outbox must commit
  atomically. Same-key/same-payload replay returns the original result;
  changed payload conflicts.
- A recalled, expired, missing or otherwise ineligible lot must not be consumed
  without an explicit host-approved exception policy.

## Scope of this milestone

M28 adds pure-Dart command/result contracts and an authorized application
service. The durable SQLite transaction adapter and schema migration are not
included in this milestone and must not be represented as production-ready
fulfillment until M29 is complete and tested.

## Follow-up

M29 implements schema migration and SQLite fulfillment persistence, including
partial fulfillment, allocation reconciliation, movement ledger integration,
idempotency replay/conflict, rollback, restart and independent-connection tests.
