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


## Durable Kitchen sync journal (M13)

- The scope cursor and ticket event row must be appended in the same SQLite transaction as the corresponding ticket mutation.
- Dispatch idempotency replays must not append duplicate sync events. Successful ticket transitions append one full committed snapshot; rejected/stale commands append none.
- Cursor positions are monotonically increasing per trusted scope. Never use timestamps as ordering keys.
- Replay must enforce exact scope, reject future cursors, cap page size, and return strictly ordered events with a cursor at the last event.
- Retention is explicit. A cursor older than the retained floor returns an expired result with no partial events; the host must obtain a fresh authorized snapshot.
- Keep the durable journal separate from the dispatch outbox: the outbox tracks publication attempts, while the journal supports replay/recovery.
- Host owns retention scheduling, authorization, transport and advertised retention window. Do not silently prune active client cursors.


## Atomic sync snapshot (M15)

- Implement `KitchenTicketSyncSnapshotPort` by reading ticket rows and the journal high-water cursor inside one SQLite transaction.
- Do not read tickets and cursor in separate autocommit statements and claim a consistent snapshot.
- Cursor remains scope-wide even when stationId filters returned tickets.
- Snapshot reads must not append journal rows or mutate the high-water mark.
- Host authorization remains required before calling the adapter.
