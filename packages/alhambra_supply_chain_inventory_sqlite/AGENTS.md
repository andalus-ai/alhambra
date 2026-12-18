# Supply Chain Inventory SQLite Adapter Rules

- Depend on the shared `alhambra_data.Database` contract; never create a
  parallel database or unit-of-work abstraction.
- The host owns the connection and trusted scope. Never derive tenant,
  workspace or principal authority from command DTO fields.
- Keep receipt, lot, reservation, lifecycle, idempotency, audit and outbox
  writes inside one `Database.transaction` callback.
- Use parameterized SQL and exact integer coefficient/scale quantities.
- Reservation eligibility requires released status, matching product,
  warehouse, unit and scale, and a non-expired lot. Revalidate inside the
  transaction; allocate FEFO and never return partial success.
- Lifecycle updates must use the scoped lot identity and expected revision;
  replay/conflict checks, lot update, audit and outbox must be atomic.
- Quality release requires evidence and rejects hard-expired lots. Recall
  prevents new reservations but must not silently rewrite existing balances.
- Keep migrations versioned and reject newer unsupported schema versions.
- Outbox delivery is at-least-once; this adapter only persists events.
- Add file-backed migration, restart, rollback injection, idempotency replay
  and conflict, and independent-connection over-reservation tests.
- Do not add Flutter or sqflite dependencies here. The host selects FFI or
  mobile database adapters.


- Keep movement writes in the same transaction as lot balance/status,
  idempotency, audit and outbox effects.
- Every movement rechecks expected revision, warehouse scope, lot status,
  exact quantity scale and available quantity (on-hand minus reserved).
- Unreserved issue/waste/disposal/adjustments must never reduce on-hand below
  reserved. Zero balance becomes depleted or disposed in that transaction.
- Movement history is append-only; corrections are compensating movements.
- Add migration, restart, rollback, idempotency and competing-writer tests.

- Reservation fulfillment must decrement on-hand and reserved balances together for each original allocation and append an `issue` movement in the same transaction.
- Partial fulfillment must preserve remaining allocation quantities; reject over-fulfillment and ineligible/recalled/expired lots.
- Persist fulfillment allocation history and idempotency, audit and outbox atomically; never dual-write outside the transaction.

- Fulfillment consumes only remaining original reservation allocations; decrement on-hand and reserved balances together and append canonical issue movements atomically.
- Persist fulfillment/allocation history, idempotency, audit and outbox in the same transaction.
- Releasing a partially fulfilled reservation must release only its unfulfilled allocation remainder.
- Schema v5 migration must preserve existing records; test replay, rollback, restart and competing writers.

- A reservation with a complete fulfillment is terminal and must be exposed as `fulfilled`, not `active`. Project this from the canonical fulfillment ledger where legacy schema constraints prevent a stored state update.
- Reject release of fully fulfilled reservations; partial fulfillment remains releasable only for its unconsumed remainder.
