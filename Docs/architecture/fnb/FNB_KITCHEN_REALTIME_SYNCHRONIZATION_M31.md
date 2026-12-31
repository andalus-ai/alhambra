# F&B Kitchen real-time synchronization and durable reconciliation M31

## Goal

Make reconnect and live-event delivery converge on one authoritative board state without treating transport ordering or notification delivery as durable truth.

## Existing foundation retained

- `KitchenTicketSyncPort` and `KitchenTicketSyncWakeupPort` are host-injected notification boundaries.
- `KitchenTicketSyncReplayPort` provides ordered, scope-bound durable journal replay.
- `KitchenTicketSyncCheckpointPort` provides compare-and-set cursor advancement.
- `KitchenTicketSyncSnapshotPort` provides an atomic ticket snapshot plus its matching journal cursor.
- `KitchenTicketSyncSession` owns subscription/replay/snapshot handoff and bounded notification coalescing.
- `KitchenBoardSyncCoordinator` remains a lightweight direct-stream compatibility path; it is not a substitute for durable replay/checkpoint semantics.

## Reconnect and ordering contract

1. Re-establish the authorized notification subscription before reconciling the durable journal.
2. Load the saved checkpoint and replay every retained event strictly after it, in cursor order.
3. Apply each event idempotently before advancing the checkpoint with compare-and-set.
4. Treat duplicate or out-of-order transport notifications only as wakeups. Never advance a durable cursor from transport delivery order.
5. If the cursor has expired, apply a fresh authorized snapshot and only then replace the checkpoint with that snapshot's cursor.
6. Bound buffered notifications. Overflow must force snapshot recovery rather than silently dropping an unknown range.
7. A reconnect must preserve the durable checkpoint; it must not reset to the current head and skip missed events.
8. Reject foreign-scope cursors/events and fail visibly on checkpoint conflicts, replay contract violations or recovery limits.

## Relationship to M29/M30

- A realtime event is not proof that a specific operator command was reconciled.
- The M30 per-ticket reconciliation-required marker is cleared only by a successful authoritative ticket read for the matching station scope.
- A transport notification, replay callback, event deduplication result or local board projection must not clear that marker by itself.
- No stale command is replayed. Realtime recovery repairs read state; it does not resubmit operator intent.

## Ownership

The host owns transport implementation, authentication, authorization, durable journal persistence, retention, checkpoint storage and atomic snapshot/query semantics. Kitchen owns only the synchronization protocol orchestration and local projection callback. No concrete WebSocket/SSE dependency, background retry worker, duplicate event bus or new UI primitive is introduced.

## Validation

Added session regressions for reconnecting after missed transport delivery and for duplicate notifications coalescing into one idempotent journal application. Existing tests cover atomic snapshot handoff, cursor expiry, per-event checkpointing, failed apply, checkpoint conflicts, bounded page/recovery work and foreign-scope rejection.

Flutter/Dart SDK availability and CI results must be checked on the PR; no local test pass is claimed here.
