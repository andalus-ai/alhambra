# Realtime Event Ordering and Checkpoints — RT-08

## Purpose

RT-08 adds a transport-neutral client contract for ordered subscription events and consumer-managed checkpoints. It builds on RT-07 acknowledged subscription recovery. It does not implement a server, persistence adapter, durable event log, or replay engine.

## Ordering contract

- The server assigns a positive integer `sequence` to each event within a subscription.
- Sequence numbers are monotonically increasing and contiguous for that subscription's logical stream.
- Sequence numbers are not globally comparable across subscriptions.
- The sequence belongs in the realtime envelope's `sequence` field; the event payload's `sequence` is accepted as a compatibility fallback.
- An optional opaque string `cursor` may accompany the event in its payload.

The client suppresses events whose sequence is less than or equal to the last committed checkpoint. A forward gap is emitted through `RealtimeSubscriptionCoordinator.gaps`; it is not delivered through the ordinary event stream. Missing or malformed sequence/cursor metadata is reported through `orderingIssues`.

## Consumer commit semantics

Receiving an event does not advance its checkpoint. The consumer must:

1. Receive the next ordered event.
2. Successfully process it in its own application boundary.
3. Call `commitEvent(event)`.
4. Await completion before treating the checkpoint as committed.

The coordinator persists the checkpoint before advancing its in-memory committed position. A failed store write leaves the previous position active. Only one uncommitted event per subscription is admitted at a time; later events are reported as a gap until the consumer commits or the session is reattached.

A consumer should make its business-side processing and checkpoint persistence transactionally consistent where possible. This package cannot create a cross-database transaction between the consumer's domain store and its checkpoint store. Consumers must make handlers idempotent and reconcile with their authoritative domain source.

## Checkpoint storage

`RealtimeSubscriptionCheckpointStore` exposes asynchronous `load` and `save` operations keyed by subscription ID. The package includes an in-memory implementation for tests and ephemeral use. Production hosts must inject a durable implementation.

A durable implementation should:
- atomically persist sequence and cursor together;
- reject checkpoint regression;
- survive process restart according to its declared durability contract;
- isolate tenant/principal scope in its storage key or storage boundary;
- avoid logging sensitive selectors or event payloads.

## Resume contract

Resume is disabled by default. A host may set `supportsServerResume: true` only after the server implements the contract. On subscribe, the client then sends `resume_after_sequence` and, when present, `resume_cursor` from the last committed checkpoint.

The server must independently authorize the subscription, validate the checkpoint against that subscription's stream, enforce retention policy, and replay all retained events after the requested position or explicitly report that recovery is impossible. A resume request is not proof that the server supports replay. No automatic replay or business-command retry is performed by the client.

## Non-goals and guarantees

RT-08 provides per-subscription duplicate suppression, gap signaling, and explicit checkpoint persistence hooks. It does not provide exactly-once processing, global ordering, durable delivery by itself, server-side retention, event backfill, or cross-resource atomicity. If a gap cannot be recovered from the server, the host/domain consumer must reconcile from its durable source of truth.

## Tests

`test/realtime_subscription_ordering_test.dart` covers ordered delivery, duplicate suppression, explicit checkpoint commits, gap reporting, opt-in resume metadata, and malformed sequence metadata. The existing RT-07 coordinator fixture now includes a sequence value.
