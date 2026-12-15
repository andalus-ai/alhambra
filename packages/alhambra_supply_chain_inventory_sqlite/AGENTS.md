# Supply Chain Inventory SQLite Adapter Rules

- Depend on the shared `alhambra_data.Database` contract; never create a
  parallel database or unit-of-work abstraction.
- The host owns the connection and trusted scope. Never derive tenant,
  workspace or principal authority from command DTO fields.
- Keep all receipt, lot, idempotency, audit and outbox writes inside one
  `Database.transaction` callback.
- Use parameterized SQL and exact integer coefficient/scale quantities.
- Do not mark received stock as released or reserve it in this package.
- Do not claim exactly-once outbox delivery; this adapter only persists the
  outbox event.
- Keep migrations versioned and reject newer unsupported schema versions.
- Add file-backed restart, rollback injection, idempotency replay/conflict,
  duplicate source, and independent-connection tests.
- Do not add Flutter or sqflite dependencies here. The host selects FFI or
  mobile database adapters.
