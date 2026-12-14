# F&B SQLite adapter rules

These rules apply to `modules/fnb/ky_kitchen_sqlite/**`.

- Keep storage implementations outside `ky_kitchen`; the domain package
  defines contracts and must not acquire a SQLite dependency.
- Implement only the public kitchen transaction/outbox ports. Do not import
  private Commerce, POS, Finance, Inventory or host implementation details.
- Trusted scope and payload fingerprints are host inputs, not values inferred
  from UI, order DTOs or database filenames.
- Keep dispatch claim, all ticket writes and outbox append in one SQLite
  transaction. Preserve the composite scope/idempotency uniqueness rule.
- Apply `KitchenOrderRevisionPlan` against persisted tickets while holding the
  write transaction. Never overwrite in-progress/closed/legacy tickets or
  infer cancellation from missing lines/stations.
- Keep event delivery at-least-once and require current lease-token checks for
  ack/retry. Ensure expired final-attempt leases reach dead letter.
- Preserve source line/product/menu IDs, modifiers, dietary/allergen tags,
  notes and service context in ticket serialization.
- The host owns database path, encryption, access control, backup/restore,
  lifecycle, authentication, authorization, worker scheduling and publisher.
- Dead-letter replay must be authorized and audited by the host.
- Do not claim distributed atomicity with Commerce.
- Run `dart format lib test`, `dart analyze` and `dart test`; report exact
  results and do not claim unexecuted checks.
