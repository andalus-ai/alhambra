# F&B Kitchen per-ticket action concurrency M28

## Scope

Allow durable operator actions on different Kitchen tickets to proceed
independently while suppressing duplicate in-flight actions for the same ticket.

## Decision

- Track in-flight durable actions by immutable ticket ID, not with one global
  action lock.
- A repeated action request for a ticket already being transitioned returns
  `null` without creating another durable command.
- Actions for different tickets may be in flight concurrently.
- Preserve the aggregate `actionInProgress` signal for existing consumers and
  expose `isActionInProgress(ticketId)` for ticket-scoped presentation.
- Keep optimistic concurrency authoritative at the durable transition port:
  each command still carries the current expected stage and state version.
- Every completed outcome still triggers a durable refresh. Request-generation
  fencing ensures an older refresh cannot overwrite a newer one.

## Reuse and ownership

`ky_kitchen` owns UI coordination and per-ticket in-flight presentation.
The host-composed durable transition adapter remains authoritative for
idempotency, expected-stage/state-version checks, authorization and persistence.
No lock service, event bus, second transition engine or storage dependency is
introduced.

## Validation

- Added a deterministic async coordinator test with two independently delayed
  durable transitions.
- Verified duplicate in-flight action on the same ticket is suppressed.
- Verified a second ticket can transition while the first remains pending.
- Verified completion of both actions reconciles the board to both persisted
  ticket states, even when responses complete out of order.
- Source-level review only; Flutter/Dart is unavailable locally, so formatter,
  analyzer and tests were not run in this environment. GitHub Actions is the
  execution gate.
