# Supply Chain Inventory SQLite adapter

This package implements receiving, lot lifecycle transitions and transactional
reservations against the shared `alhambra_data.Database` /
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

## Lifecycle guarantees

- Status changes are scoped by tenant/workspace and warehouse membership,
  checked against the expected revision, and idempotent.
- Quality release requires a referenced evidence record and rejects a lot
  whose hard expiry is at or before the transition instant. The host policy
  must verify evidence; this adapter cannot inspect external documents.
- Recall requires a traceable case reference and prevents future reservations
  through the existing released-only allocation predicate.
- Lot update, idempotency, audit and outbox records commit atomically.
- Physical disposition, depletion and disposal are intentionally not exposed
  as status-only transitions; they require quantity-reconciling movements.

## Schema

Schema v4 supports zero on-hand balances and lifecycle statuses and bounded reservation balances. It
rebuilds the original lot table transactionally when upgrading earlier
versions, preserving existing rows, and adds reservation headers,
allocations and scoped operation idempotency. Lifecycle uses the existing
shared tables and does not create a second lot ledger.

## Explicit boundaries

Outbox rows are durable pending events only; delivery remains at-least-once
and is delegated to the established dispatcher pattern. The host owns database
path, lifecycle, encryption/backup policy, identity, authorization and trusted
scope. This adapter does not claim server-side multi-device stock authority,
encryption at rest or cross-device sync. Run native sqflite integration
separately from the pure-Dart SQLite adapter tests.

## Stock movements and schema v4

The adapter supports unreserved issue, waste, disposal and positive/negative
adjustments. It checks exact quantity scale, expected lot revision, warehouse
scope and available quantity (on-hand minus reserved) in the transaction.
The lot balance/status, append-only movement ledger, movement idempotency,
audit and outbox records commit atomically. A zero balance becomes depleted,
or disposed for a disposal movement. Reserved quantities cannot be consumed
through this path.

Schema v4 transactionally rebuilds the lot table to permit zero on-hand
quantity while preserving `0 <= reserved <= onHand`, and adds scoped movement
and movement-idempotency tables. Historical movement rows are never edited;
corrections are compensating movements. Outbox delivery remains host-owned.

## Reservation completion projection

A fully fulfilled reservation is terminal and is exposed as `fulfilled` with its completion timestamp. Schema v5 retains the legacy stored `active` state for compatibility; the SQLite reservation adapter derives the authoritative terminal state from the fulfillment ledger. A fulfilled reservation cannot be released. Partially fulfilled reservations remain active and may release only their remaining reserved balance.
