# F&B Kitchen durable transition conflict recovery M29

## Goal

Make durable ticket-action outcomes understandable and safe under stale state,
duplicate delivery, idempotency conflicts and uncertain network outcomes.

## Outcome mapping

| Durable outcome | Operator feedback | Recovery |
| --- | --- | --- |
| applied | Action saved | Refresh authoritative ticket state |
| duplicate | Action was already applied | Refresh; do not represent as a second write |
| staleState | Ticket changed before this command | Refresh and require a fresh operator intent |
| idempotencyConflict | Command ID was reused with a different payload | Do not retry; investigate command identity |
| ticketNotFound | Ticket is no longer present in the trusted scope | Refresh the scoped board |
| unavailable | Commit status may be unknown | Refresh/reconcile before any new attempt |

A thrown transition/transport error is also an uncertain commit outcome. The
request may have reached the durable adapter even if the client did not receive
a response. The coordinator therefore preserves the existing ticket snapshot,
surfaces uncertainty, and does not automatically retry.

## Implementation boundary

- `KitchenTicketTransitionFeedback` is presentation guidance, not a durable
  state or a substitute for adapter outcomes.
- `KitchenBoardAsyncCoordinator` maps typed outcomes and performs the
  authoritative refresh already owned by its query port.
- `KitchenBoardOperationalScreen` reuses its existing MaterialBanner feedback
  surface; no additional live-region atom or event channel is introduced.
- Host-composed adapters remain authoritative for trusted scope,
  authorization, idempotency, transactionality and optimistic concurrency.
- A later operator attempt is a new intent and must use a fresh command ID and
  the current ticket stage/state version. The old command is never replayed.

If an adapter returns `applied` but the follow-up query fails, the feedback
states that the write was accepted while the latest ticket state could not be
loaded. This avoids conflating a committed write with a successful read.

## Reuse and ownership

- Kitchen owns local operator feedback and read reconciliation only.
- The host and durable adapter own persistence, authorization, idempotency and
  concurrency control.
- Existing query/transition ports and operational-board feedback are reused.
- No retry service, new persistence package, event bus or duplicate transition
  engine is introduced.

## Validation

Added coordinator regressions for stale-state refresh, duplicate interpretation,
unavailable outcomes and thrown transport errors. The tests assert that no
automatic retry occurs. Flutter/Dart SDK is unavailable in the implementation
environment; formatter, analyzer and package tests were not run locally. GitHub
Actions remains the CI validation gate.
