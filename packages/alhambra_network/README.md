# alhambra_network

Pure-Dart, transport-neutral networking contracts for Alhambra. This package
defines request/response values, `NetworkClient`, interceptors, auth-token
contracts, retry/timeout policies, and WebSocket, SSE and gRPC abstractions.
It does not select or bundle an HTTP transport. The package also owns the
transport-neutral realtime envelope, JSON codec, dispatcher, subscription
intent, acknowledged subscription coordinator and event checkpoint contracts.

## Ownership

- Owns transport-neutral request/response and client contracts.
- Does not own domain API clients, endpoint schemas, tenant authorization,
  credential acquisition/refresh, application session lifecycle or host
  telemetry policy.
- Concrete transports are optional adapters. The current Dio implementation
  lives in `alhambra_network_dio`.
- Keep domain decoding and business semantics in the capability/application
  that owns the API, not in this infrastructure package.

## Use the contract

```yaml
dependencies:
  alhambra_network:
    path: ../alhambra_network
```

```dart
import 'package:alhambra_network/alhambra_network.dart';

final config = NetworkClientConfig(
  baseUri: Uri.parse('https://api.example.com'),
  timeoutPolicy: const TimeoutPolicy(),
  retryPolicy: const ExponentialBackoffRetryPolicy(),
);
```

A host supplies a concrete `NetworkClient` implementation configured with
that contract. For transport-independent unit tests, use
`MockNetworkClient` and inject a deterministic transport. The configuration
object is a shared settings value; it does not construct a transport itself.

## Realtime protocol core

Import the same `alhambra_network` public barrel for `RealtimeMessage`,
`RealtimeMessageCodec`, `JsonRealtimeMessageCodec`, `RealtimeDispatcher`
and the subscription APIs. The JSON codec currently supports protocol
version 1. The dispatcher routes messages by stable `kind`; handlers execute
sequentially and registration returns an idempotent disposer. The registry
tracks local subscription intent only.

`WebSocketTransportClient` adapts an injected `WebSocketConnector` and
`WebSocketConnection` to the shared `WebSocketClient` event contract. Hosts
provide the platform socket implementation and may inject authorization
headers.

`RealtimeSessionClient` builds a negotiated session on that socket. It sends
`system.hello` with supported protocol versions and waits for `system.ready`
before reporting readiness or allowing application sends. The baseline
heartbeat uses `system.ping`/`system.pong` and fails the session when a
configured liveness deadline is missed. Server-initiated pings are answered
with a matching pong. Set `heartbeatInterval: Duration.zero` to disable
client heartbeat scheduling when the server/transport owns liveness.

The session layer applies bounded FIFO outbound writes (default 256 pending
frames / 4 MiB) and rejects inbound text frames above the configured byte
limit (default 1 MiB). Capacity includes the in-flight write. Overflow is
reported to the caller; accepted frames are never silently dropped. A failed
write rejects later queued frames because ordering on that connection is no
longer trustworthy. These controls provide memory/backpressure bounds, not
acknowledgement, durable delivery or exactly-once semantics.

`RealtimeSubscriptionCoordinator` layers acknowledged remote operations on
the local registry. The host calls `attach(session)` only after a fresh
`RealtimeSessionClient` reaches `ready`; the coordinator restores each
desired subscription and waits for a matching server acknowledgement.
`detach()` preserves desired intent; `unsubscribe()` removes intent only
after server acceptance (or immediately while detached). Events are forwarded
only for currently acknowledged subscriptions.

The RT-07 wire contract uses application message kinds
`realtime.subscription.subscribe`, `realtime.subscription.unsubscribe`,
`realtime.subscription.ack` and `realtime.subscription.event`. Requests
carry `request_id`, `subscription_id`, `selector` and `operation`.
Acknowledgements echo `request_id`, `subscription_id` and `operation`,
and include boolean `accepted` plus optional `error_code`. Events carry
`subscription_id` in their payload. Servers must authorize selectors against
the authenticated principal and tenant; a selector is never authorization
proof.

## RT-08 event ordering and checkpoints

`RealtimeEventCheckpointTracker` classifies subscription events using the
server-issued positive integer `RealtimeMessage.sequence`, scoped monotonically to
one subscription. An optional opaque string `payload.cursor` is retained as
the resume token. Events without a positive integer sequence are rejected.
The first observed event establishes the local baseline; subsequent events
are classified as contiguous, duplicate/stale, or a gap.

Classification is not acknowledgement. The tracker never advances a
checkpoint when an event is merely received. The consumer processes the
event, then calls `decision.commit()`; the tracker persists only the next
contiguous sequence. Duplicate/stale events are suppressed and do not advance
the store. A gap is surfaced with its expected sequence and cannot be committed
through the normal method. After backfill or reconciliation from an
authoritative domain snapshot, the consumer may explicitly call
`commitAfterGapRecovery()` to advance beyond the gap.

Hosts implement `RealtimeSubscriptionCheckpointStore` and provide durable,
atomic replacement per subscription. Checkpoint persistence alone does not
make business side effects atomic with the checkpoint: consumers must use
their own transaction/outbox/inbox strategy or make handlers idempotent.
The tracker serializes operations per subscription and rejects stale commit
decisions when the checkpoint has changed.

The current RT-07 subscribe wire contract does not negotiate cursor resume.
RT-08 therefore provides client-side ordering/checkpoint primitives only; it
does not automatically attach a cursor to subscribe requests, request server
backfill, or claim durable replay. A future server contract must define cursor
retention, resume semantics, sequence scope/reset behavior and gap recovery
before those features are enabled. Domain consumers must still reconcile
against their authoritative source of truth.

`RealtimeSendQueue` is also available as a standalone transport-neutral
primitive. Its sender must represent one ordered write operation. Discarding
pending frames does not cancel a platform write that has already started.

## Policy boundaries

- Configure authentication at the host boundary with an injected token
  provider/interceptor. This package does not refresh credentials or establish
  an authenticated principal.
- Retry is opt-in. Apply it only where the operation is safe to repeat or
  protected by a server-enforced idempotency contract. A client-side
  `idempotencyKey` field is not proof that the server honors it.
- Choose request/stream timeouts to match the operation. Long-lived streaming
  connections need different limits from ordinary API calls.
- Logging/interceptors must not expose credentials, personal data or request
  bodies containing secrets. The host owns redaction and retention.
- Connectivity state is advisory and is not a substitute for handling actual
  request failures.

## Verification

Run `dart analyze` and `dart test` from this package directory.
Focused realtime tests include `test/realtime_event_checkpoint_test.dart`
and `test/realtime_subscription_coordinator_test.dart`. Pure-Dart tests do
not verify a live backend, cursor retention/backfill, TLS, DNS, native
platform behavior or a concrete transport.


## RT-09 server subscription and recovery contract

The versioned wire value types are available through
`RealtimeSubscriptionProtocol`, `RealtimeSubscriptionResumePosition`,
`RealtimeSubscriptionRecoveryMetadata`,
`RealtimeSubscriptionReplayComplete` and
`RealtimeSubscriptionRecoveryRequired`. Subscription operation envelopes use
schema `alhambra.realtime.subscription` version 1. The complete backend
contract is specified in
`Docs/architecture/REALTIME_SERVER_SUBSCRIPTION_CONTRACT_RT09.md`.

RT-09 defines durable, contiguous per-subscription sequence assignment,
optional resume positions, explicit cursor-expired/unsupported outcomes and a
replay-complete barrier. A server must capture a replay high-water mark,
buffer concurrent live events, emit replay through the barrier, then flush
buffered live events in order. Authorization and tenant isolation are always
server-owned. Resume remains opt-in and must not be enabled until the backend
implements the full contract; a cursor is never authorization proof.


## RT-09 server recovery contract

The versioned `alhambra.realtime.subscription` schema defines optional
`resume: { after_sequence, cursor }` metadata, explicit recovery outcomes and
a replay-complete high-water barrier. The cursor is opaque metadata, never
authorization. The backend derives tenant/principal from the authenticated
connection, persists events before publishing, and must not silently downgrade
an expired or unsupported resume request to live-only delivery.

See [the RT-09 server subscription contract](../../Docs/architecture/REALTIME_SERVER_SUBSCRIPTION_CONTRACT_RT09.md)
for the canonical wire and security contract.

## RT-10 backend conformance

Backend integration tests can import
`package:alhambra_network/alhambra_network_testing.dart` and implement
`RealtimeSubscriptionConformanceAdapter`. The shared suite verifies
transactional sequence continuity, replay/live barrier ordering, explicit
retention and cursor failures, and tenant authorization without exposing
retention metadata.

See [the RT-10 backend conformance harness](../../Docs/architecture/REALTIME_BACKEND_CONFORMANCE_RT10.md).
