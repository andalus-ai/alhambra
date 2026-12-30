# RT-08 — Event Ordering, Checkpoints and Gap Recovery

## Status

Client-side contract implementation. This milestone does not change the RT-07 wire contract and does not claim server-backed replay.

## Goals

- Define per-subscription event ordering from server-issued sequence metadata.
- Distinguish event receipt from successful consumer processing.
- Suppress duplicate/stale events using a committed checkpoint.
- Detect sequence gaps without silently advancing over missing events.
- Keep persistence transport-neutral and injectable.
- Make recovery an explicit consumer/backend decision.

## Event metadata

Subscription events use the existing `RealtimeMessage.sequence` envelope field. RT-08 requires it to be a non-negative integer, monotonically increasing within one subscription. It is not globally ordered across subscriptions. An optional non-empty string `payload.cursor` carries an opaque server resume token.

The server must define sequence scope, initial baseline, reset behavior and cursor validity. The first event observed by a fresh local tracker establishes its baseline when no checkpoint exists. This is not proof that earlier events were not missed.

## Checkpoint contract

`RealtimeSubscriptionCheckpoint` stores the subscription ID, committed integer sequence and optional opaque cursor. `RealtimeSubscriptionCheckpointStore` provides `load` and `save`. Implementers must make each save an atomic replacement for that subscription. The package does not choose a database or storage engine.

The tracker serializes classification/commit operations per subscription. Classification returns one of:

- `inOrder`: next contiguous event; consumer may call `commit()` after processing.
- `duplicate`: sequence is at or behind the committed checkpoint; no checkpoint advance is required.
- `gap`: sequence is ahead of the expected next value; the missing range is exposed through `expectedSequence` and the consumer must recover.

A decision is tied to the checkpoint observed during classification. If another event commits first, the stale decision is rejected and must be classified again. This prevents a previously classified event from overwriting a newer checkpoint.

## Consumer processing protocol

1. Receive a subscription event from RT-07.
2. Call `classify(subscriptionId, message)`.
3. Ignore a duplicate, or process an in-order event.
4. After successful processing, call `commit()`.
5. If a gap is reported, request server backfill if supported or reconcile from an authoritative domain snapshot.
6. Only after reconciliation, call `commitAfterGapRecovery()`.

Do not commit before processing. If a handler crashes after its side effect but before checkpoint save, the event may be delivered again; handlers must be idempotent or coordinate effects and checkpoint in an application-owned transaction/inbox/outbox. Conversely, a checkpoint store cannot make external side effects atomic.

## Resume and delivery guarantees

RT-07 currently defines subscribe/unsubscribe/ack/event but no resume cursor request or backfill response. RT-08 intentionally does not add a cursor to subscribe requests. A future server protocol must define cursor retention, resume behavior, gap/backfill response shape, sequence reset semantics and authorization before client reconnect can safely resume.

No exactly-once, at-least-once, durable delivery, replay, global ordering or cross-session ordering guarantee is claimed by this milestone.

## Tests

`test/realtime_event_checkpoint_test.dart` covers event receipt without commit, duplicate/stale suppression, gap detection and explicit recovery, checkpoint reload, malformed sequence rejection, and independent per-subscription checkpoints.

Run from `packages/alhambra_network`:

```sh
dart format lib test
dart analyze
dart test
```

These commands have not been executed in the remote editing environment.
