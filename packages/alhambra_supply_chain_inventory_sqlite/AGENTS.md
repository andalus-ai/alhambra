# Supply Chain Inventory SQLite Adapter Rules

- Depend on the shared `alhambra_data.Database` contract; never create a parallel database or unit-of-work abstraction.
- The host owns the connection and trusted scope. Never derive tenant, workspace or principal authority from command DTO fields.
- Keep receipt, lot, reservation, lifecycle, movement, idempotency, audit and outbox writes inside one `Database.transaction` callback.
- Use parameterized SQL and exact integer coefficient/scale quantities.
- Reservation eligibility requires released status, matching product, warehouse, unit and scale, and a non-expired lot. Revalidate inside the transaction; allocate FEFO and never return partial success.
- Lifecycle updates must use the scoped lot identity and expected revision; replay/conflict checks, lot update, audit and outbox must be atomic.
- Every stock movement rechecks expected revision, warehouse scope, lot status, exact scale and available quantity inside the transaction.
- Unreserved issue/waste/disposal/adjustments may consume only available quantity; never reduce on-hand below reserved quantity.
- A zero balance transitions to depleted or disposed in the same transaction. A lot with outstanding reservations cannot reach zero.
- Keep movement rows append-only; corrections use compensating movements, never edits/deletes.
- Outbox delivery is at-least-once; this adapter only persists events.
- Keep migrations versioned and reject newer unsupported schema versions.
- Add file-backed migration, restart, rollback injection, idempotency replay and conflict, and independent-connection concurrency tests.
- Do not add Flutter or sqflite dependencies here. The host selects FFI or mobile database adapters.
