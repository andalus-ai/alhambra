# Supply Chain Inventory SQLite adapter

This package implements receiving and the first transactional reservation
slice against the shared `alhambra_data.Database` /
`DatabaseTransaction` contract. The host opens and owns the concrete
connection, then supplies it here.

## Reservation guarantees

- FEFO allocation across eligible released lots, ordered by expiry, receipt
  time and stable lot ID; no-expiry lots sort last.
- Exact integer coefficient/scale arithmetic; unit code and scale must match.
- The adapter re-reads stock inside a SQLite `BEGIN IMMEDIATE` transaction,
  revalidates status, expiry, availability and lot revision, then updates all
  lot reservation balances atomically.
- Insufficient stock never returns partial allocations and rolls back all
  reservation, balance, audit and outbox writes.
- Scoped idempotency replay returns the original reservation; changed
  fingerprints conflict.
- Release returns the complete active reservation balance, increments lot
  revisions, and persists a release audit/outbox event atomically.
- Outbox rows are durable pending events only. Delivery remains at-least-once
  and is delegated to the established dispatcher pattern.

## Schema

Schema v3 rebuilds the original lot table to remove M23's initial-state-only
constraints, preserve all existing rows, allow released/lifecycle statuses
and bounded reservation balances, and adds reservation headers, allocations
and scoped operation idempotency. The migration is transactional.

## Explicit boundaries

Only lots already in `released` status are reservable. M25 does not implement
the quality-release/status-transition workflow; that remains a separate
policy-controlled capability. M25 supports whole-reservation release only:
partial consumption, partial release, reservation expiry/timeout, picking,
stock movement and dispatch are not implemented.

The host owns database path, lifecycle, encryption/backup policy, identity,
authorization and trusted scope. This adapter does not claim server-side
multi-device stock authority, encryption at rest or cross-device sync. Run
native sqflite integration separately from the pure-Dart SQLite adapter tests.
