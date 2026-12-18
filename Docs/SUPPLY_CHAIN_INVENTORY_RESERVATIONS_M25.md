# Supply Chain Inventory reservation and concurrency — M25

## Scope

M25 implements the application and SQLite persistence path for lot reservation
and whole-reservation release. It builds on the existing pure-Dart reservation
commands and allocation models; it does not create a second stock ledger.

## Reservation rules

- The host resolves trusted tenant/workspace/principal/warehouse scope.
- The application service authorizes product/warehouse reservation and release
  of the reservation resource.
- The adapter operates only on lots in `released` status with matching
  product, warehouse, unit code and exact quantity scale.
- Hard-expired lots are excluded at the command's requested instant. Best-before
  is not treated as a hard expiry.
- FEFO order is expiry ascending, then received time, then stable lot ID;
  no-expiry lots are last.
- All candidate selection, availability checks, reservation rows, lot balance
  updates, idempotency result, audit and outbox writes occur in one
  `Database.transaction`. The SQLite FFI adapter acquires `BEGIN IMMEDIATE`
  before the callback, serializing competing writers.
- Every affected lot's revision increments. The update predicates include the
  observed revision and available balance. A mismatch aborts the transaction.
- If total eligible quantity is insufficient, no allocation or side effect is
  committed; partial reservation is never returned.

## Idempotency and release

Reservation and release use scoped operation idempotency keys and versioned
canonical fingerprints. Same-key/same-payload replay returns the original
reservation result; same-key/different-payload conflicts.

Release restores the complete unconsumed allocation balance, increments each
lot revision and writes one release audit/outbox event atomically. A second
release with the same key is idempotent. A new release key against an already
released reservation is a state conflict.

## Schema v3 migration

The v3 migration rebuilds the original lot table transactionally because the
M23 initial schema constrained reserved quantity to zero and lot status to
`received`. Existing lot rows are copied without changing quantity, status,
revision or metadata. The new constraints permit bounded reservation balances
and the documented lot status vocabulary. Reservation headers, allocation
rows and scoped operation idempotency are added in the same migration.

## Explicit non-goals and follow-ups

- Only already-released lots are reservable. M25 does not implement the
  evidence-based quality release or lot status-transition adapter.
- Partial consumption, partial release, reservation expiry/timeout, picking,
  stock movements, and reservation-to-order fulfilment are not implemented.
- Durable outbox rows are written but not dispatched. Delivery is at-least-once.
- Local SQLite is not a shared server authority for multiple devices.
- Native Android/iOS sqflite execution, encryption, backup/restore and
  cross-device synchronization are not claimed.

M26 should address the trusted lifecycle/status transition implementation and
evidence policy before claiming an end-to-end receiving-to-reservation path.
