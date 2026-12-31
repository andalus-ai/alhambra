# Realtime Server Subscription Contract — RT-09

## Status and ownership

RT-09 specifies the interoperable server contract required by the RT-07 acknowledged subscription lifecycle and RT-08 event checkpoints. It adds transport-neutral wire value types and validation helpers in `alhambra_network`; it does not implement a server, database, event log, retention engine, authorization provider or replay worker.

The backend owns durable sequence assignment, authorization, event retention, cursor validation, replay and the replay-to-live handoff. A host must not enable resume merely because the client library exposes the types.

## Stable identifiers and schema

The subscription schema identifier is `alhambra.realtime.subscription`, schema version `1`. New recovery messages use:

- `realtime.subscription.replay_complete`
- `realtime.subscription.recovery_required`

Existing subscribe, unsubscribe, acknowledgement and event message kinds remain unchanged. New payload fields are additive. Producers set envelope `schema_id` and `schema_version` on subscription protocol messages; consumers reject unsupported schema versions rather than guessing.

## Sequence contract

1. Each authorized subscription resolves to one logical ordered stream.
2. The server assigns a positive integer sequence beginning at 1. It is strictly increasing and contiguous within that stream.
3. A sequence is scoped to one subscription and is never comparable across subscriptions.
4. Sequence values do not reset when a socket reconnects, a worker restarts, or a consumer reattaches. A new logical stream requires a new subscription identity/stream epoch.
5. Sequence allocation and durable event append are atomic. The server must persist the event before publishing it to connected subscribers.
6. Wall-clock timestamps are not ordering keys.

The event envelope carries `sequence`; the payload carries `subscription_id` and may carry an opaque `cursor`. The server is authoritative for both sequence and cursor. A client-provided value never overrides server ordering.

## Subscribe and resume request

RT-07 subscribe payload fields remain:

- `request_id`: unique request correlation value.
- `subscription_id`: client-visible subscription handle.
- `selector`: capability-owned selector, validated by the server.
- `operation`: `subscribe`.

RT-09 adds optional nested `resume` metadata:

```json
{
  "request_id": "sub-123",
  "subscription_id": "orders",
  "selector": "tenant.orders",
  "operation": "subscribe",
  "resume": {
    "after_sequence": 42,
    "cursor": "opaque-server-issued-token"
  }
}
```

`after_sequence` is the last consumer-committed sequence, not the last received sequence. The cursor is optional and opaque. A server validates that the sequence and cursor identify the same position in the currently authorized subscription stream.

A resume cursor is not a bearer credential, authorization grant or tenant selector. The server derives principal and tenant from the authenticated connection and independently authorizes the selector and subscription.

## Acknowledgement and recovery outcomes

The normal RT-07 acknowledgement continues to echo `request_id`, `subscription_id`, `operation` and boolean `accepted`. An accepted subscribe acknowledgement may include a `recovery` object:

```json
{
  "request_id": "sub-123",
  "subscription_id": "orders",
  "operation": "subscribe",
  "accepted": true,
  "recovery": {
    "status": "replaying",
    "requested_after_sequence": 42,
    "replay_through_sequence": 57,
    "stream_head_sequence": 57
  }
}
```

Supported recovery statuses:

- `not_requested`: no resume position was supplied.
- `live`: subscription is attached to live delivery without replay.
- `replaying`: the server captured a replay high-water mark and is emitting retained events through it.
- `caught_up`: the requested position already equals the captured stream head; a replay-complete barrier still follows.
- `cursor_expired`: required history is no longer retained.
- `cursor_invalid`: cursor and sequence do not identify the same valid position or the token is malformed.
- `unsupported`: this server does not implement resume for the requested stream.
- `retention_gap`: the server can identify a missing range that it cannot replay.

When recovery cannot be fulfilled, the server rejects the subscribe request and emits `realtime.subscription.recovery_required` with the recovery metadata, including the requested position and earliest retained sequence when safe to disclose. Do not disclose retention metadata to an unauthenticated or unauthorized caller; unauthorized requests receive a generic authorization failure.

The client must not silently replace an expired cursor with a live-only subscription. It must reconcile from an authoritative snapshot or another trusted source, then explicitly establish a new baseline.

## Replay-to-live handoff barrier

The server must prevent a race between historical replay and concurrent live events. The required algorithm is:

1. Authenticate the connection and authorize the selector/subscription.
2. Atomically register the subscription for live buffering and capture stream head sequence `H`.
3. Validate the resume position against retention and the stream's sequence/cursor mapping.
4. Emit every retained event with sequence greater than `after_sequence` and at most `H`, in contiguous sequence order.
5. Emit exactly one `realtime.subscription.replay_complete` message containing `subscription_id`, `replayed_through_sequence: H`, and `stream_head_sequence: H`.
6. Flush buffered live events with sequence greater than `H` in ascending contiguous order, then continue live delivery.

The barrier is emitted even when no replay events were necessary. Buffered live events must not overtake replay events or the barrier. If the server cannot maintain the buffer or detect a missing sequence, it must terminate/reject the recovery attempt with an explicit failure; it must not claim successful replay.

Replay-complete payload example:

```json
{
  "subscription_id": "orders",
  "replayed_through_sequence": 57,
  "stream_head_sequence": 57
}
```

## Retention and expired cursors

Let `E` be the earliest retained sequence and `A` the requested `after_sequence`. Complete replay is possible only if the server retains every required event after `A` through the captured head. If `A < E - 1`, the server reports `cursor_expired` or `retention_gap`; it must not start at `E` and imply continuity.

Retention policy is server-owned and should define maximum age, capacity, tenant isolation, compaction and operational observability. The server may expose `earliest_available_sequence` and `stream_head_sequence` only after authorization.

Opaque cursors should be integrity protected and bound to the tenant, principal scope, subscription/stream identity, sequence and expiry/retention epoch. Rotation or invalidation must produce an explicit recovery outcome.

## Event append, durability and delivery

A production backend should append the domain event and its subscription sequence through a transactionally consistent event log or transactional outbox. Sequence allocation must not create gaps for rolled-back events. Publication may be at-least-once; clients deduplicate using the committed sequence.

The protocol does not claim exactly-once processing. A consumer can perform a business side effect and crash before committing its checkpoint. Consumers therefore need idempotent handlers or an application-owned inbox/outbox/transaction strategy. The server's durable log and the consumer's business database are not one distributed transaction.

## Security and tenant isolation

- Authenticate before accepting subscription operations.
- Authorize every selector against the authenticated principal and tenant.
- Bind subscription IDs and cursors to server-side authorized subscription state; neither is authorization proof.
- Revalidate authorization when permissions change and before replaying retained data.
- Never trust tenant IDs, principal IDs, role claims or access scopes supplied in payloads.
- Prevent cross-tenant sequence/cursor lookup and timing/data leakage.
- Apply quotas to active subscriptions, replay ranges, buffer sizes, retention and concurrent recovery.
- Redact cursor values, selectors and event payloads from logs.
- Define cancellation and cleanup when a connection closes or authorization is revoked.

## Compatibility and rollout

- RT-07 remains valid for subscribe/unsubscribe/ack/event without resume.
- RT-08 remains client-side checkpoint classification and explicit commit.
- RT-09 resume is opt-in. The host enables it only for a backend that implements this complete contract.
- A backend that does not support recovery returns `unsupported`; it must not silently ignore a supplied resume position.
- Schema changes are additive within schema version 1. Incompatible changes require a new schema version and an explicit compatibility policy.

## Conformance scenarios

A backend implementation should prove:

1. concurrent appends receive unique contiguous sequence values per subscription;
2. rollback does not consume a published sequence;
3. replay is complete and ordered through a fixed high-water mark;
4. concurrent live events are buffered and emitted only after replay completion;
5. cursor/sequence mismatch is rejected;
6. expired retention returns an explicit recovery-required outcome;
7. unauthorized users cannot replay another tenant's events or inspect its retention metadata;
8. reconnect preserves the stream sequence and does not create a new logical stream;
9. cancellation, connection loss and authorization revocation release buffers and subscription resources;
10. duplicate publication is safe for checkpoint-based consumers.

Pure-Dart client tests cannot establish backend conformance. Each server adapter must run integration tests against its durable event store and authenticated tenant boundary.
