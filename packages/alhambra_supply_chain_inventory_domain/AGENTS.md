# Supply Chain Inventory Domain Package Rules

- Keep this package pure Dart and framework independent.
- This package owns canonical Inventory domain contracts; it does not own
  persistence, database schema, transport, authorization or host composition.
- Keep exact quantities in integer coefficient/scale form. Do not introduce
  binary floating-point stock arithmetic or implicit unit conversion.
- All lot commands require stable idempotency keys. Lifecycle commands require
  expected revisions. Concrete adapters reject same-key/different-payload
  replays and stale revisions.
- Trusted tenant/workspace/principal/warehouse scope is resolved by the host;
  caller DTO IDs are references, never authorization.
- Reservation implementations revalidate status, expiry and availability and
  commit all allocations atomically. Never return partial success.
- Stock, lot state, audit and outbox effects must share one transaction in
  concrete implementations. Outbox delivery remains at-least-once; consumers
  deduplicate by stable event ID.
- Do not add Flutter, Riverpod, HTTP, database or plugin-runtime dependencies.
- Add deterministic tests for validation, exact reconciliation, idempotency
  contracts and revision/concurrency behavior where an implementation exists.
- Report formatter, analyzer and test results exactly; do not infer success.
