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
- Reservation result allocations must reconcile exactly to the requested
  quantity and preserve FEFO allocation order.
- Stock, lot state, audit and outbox effects must share one transaction in
  concrete implementations. Outbox delivery remains at-least-once; consumers
  deduplicate by stable event ID.
- Do not add Flutter, Riverpod, HTTP, database or plugin-runtime dependencies.
- Distinguish request idempotency from receipt source-identity uniqueness;
  fingerprint normalized typed fields with an explicit algorithm version.
- Treat FEFO proposals as advisory; revalidate exact availability and revisions
  inside the reservation transaction using independent-connection tests.
- Lifecycle implementations require legal transition rules, evidence-aware
  quality release, recall traceability, expected revisions and atomic audit /
  outbox persistence. Do not implement physical disposal/depletion as a
  status-only shortcut; reconcile exact quantities through Inventory movements.
- Stock movement commands are exact coefficient/scale quantities with an
  expected lot revision, reason and source reference. Keep movement history
  append-only; corrections are compensating movements.
- Do not represent reserved-stock fulfillment as an unreserved issue; it must
  reconcile reservation allocations and lot balances atomically.
- Do not claim partial consumption, partial release or global multi-device
  authority unless those capabilities are implemented and verified.

- Fulfillment commands use exact coefficient/scale quantities and stable idempotency keys.
- Fulfillment results preserve the original reservation allocation identity and reconcile fulfilled plus remaining quantities.
- Reserved fulfillment is distinct from unreserved stock issue; never consume arbitrary lots.

- Reservation lifecycle includes `active`, `fulfilled` and `released`. A complete fulfillment is terminal; do not allow a later release or additional consumption.
- Preserve exact fulfillment completion time when projecting a reservation as fulfilled; fulfillment history remains the source of truth.
