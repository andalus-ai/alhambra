# F&B Kitchen Real-time Synchronization (M10)

## Goal

Add optional multi-device board synchronization without introducing a realtime
transport dependency into `ky_kitchen`. Durable ticket storage remains the
source of truth. The realtime channel is a low-latency notification path.

## Contracts

- `KitchenTicketSyncPort` is host-implemented and emits committed,
  scope-bound, complete ticket snapshots.
- `KitchenTicketSyncEvent` carries a stable event ID, trusted scope selector,
  complete ticket snapshot, and occurrence time.
- `KitchenBoardSyncCoordinator` performs an initial durable snapshot before
  subscribing, deduplicates event IDs with a bounded cache, rejects foreign
  scopes and stale versions, and applies only the next monotonic ticket version.
- A revision gap, a mid-stream ticket, stream error, or reconnect triggers a
  durable read to recover missed events.
- The host owns transport, auth, authorization, durable cursor, reconnect
  backoff, network state and adapter lifecycle.

## Delivery semantics

Treat the channel as at-least-once and potentially duplicated, delayed,
reordered or interrupted. Consumers must not infer a successful write from an
event; only the durable command result is authoritative. Publishers should
publish after commit and include a stable event ID. The event snapshot must
represent the committed ticket version.

The coordinator intentionally does not attempt to solve cross-process event
ordering with wall-clock timestamps. Per-ticket `stateVersion` is the
ordering authority. A gap causes a durable snapshot rather than speculative
replay. Event-ID deduplication is bounded; correctness must not depend on the
cache surviving process restarts.

## Reconnect and fallback

Call `start()` when the board opens. Call `reconnect()` after host network
recovery or transport reconnection. Both paths snapshot durable state before
listening. A host without realtime support can continue using
`KitchenBoardAsyncCoordinator.refresh()` or schedule its own polling; polling
is not enabled implicitly by this package.

A host adapter should resume from a durable cursor where available and
resynchronize after cursor expiry. It must never trust tenant/workspace scope
from a client event payload as authorization.

## Deliberate exclusions

No WebSocket/SSE client, broker, polling timer, retry scheduler, auth client,
durable event cursor store or database implementation is included. The
existing SQLite adapter remains the durable ticket query/transition adapter;
a production outbox publisher and subscription adapter are host integration
work and must be tested against the selected transport.

## Validation

Run `dart format`, `flutter analyze` and `flutter test` for
`modules/fnb/ky_kitchen`. Add adapter conformance tests for duplicate,
out-of-order, foreign-scope, revision-gap, reconnect and cancellation cases
when a concrete transport is introduced.
