# alhambra_network

Pure-Dart, transport-neutral networking contracts for Alhambra. This package
defines request/response values, `NetworkClient`, interceptors, auth-token
contracts, retry/timeout policies, and WebSocket, SSE and gRPC abstractions.
It does not select or bundle an HTTP transport. The package also owns the transport-neutral realtime envelope, JSON codec, dispatcher and local subscription-intent registry.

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
`RealtimeMessageCodec`, `JsonRealtimeMessageCodec`, `RealtimeDispatcher` and
`RealtimeSubscriptionRegistry`. The JSON codec currently supports protocol
version 1. The dispatcher routes messages by stable `kind`; handlers execute
sequentially and registration returns an idempotent disposer. The registry
tracks local subscription intent only: it does not subscribe to a server,
authorize selectors, persist cursors or restore subscriptions after reconnect.

`WebSocketTransportClient` adapts an injected `WebSocketConnector` and
`WebSocketConnection` to the shared `WebSocketClient` event contract. Hosts
provide the platform socket implementation and may inject authorization
headers.

`RealtimeSessionClient` builds a negotiated session on that socket. It sends
`system.hello` with supported protocol versions and waits for `system.ready`
before reporting readiness or allowing application sends. The baseline
heartbeat uses `system.ping`/`system.pong` and fails the session when a
configured liveness deadline is missed. Server-initiated pings are answered
with a matching pong. Set `heartbeatInterval: Duration.zero` to disable client
heartbeat scheduling when the server/transport owns liveness.

The session layer applies bounded FIFO outbound writes (default 256 pending
frames / 4 MiB) and rejects inbound text frames above the configured byte
limit (default 1 MiB). Capacity includes the in-flight write. Overflow is
reported to the caller; accepted frames are never silently dropped. A failed
write rejects later queued frames because ordering on that connection is no
longer trustworthy. These controls provide memory/backpressure bounds, not
acknowledgement, durable delivery or exactly-once semantics.

`RealtimeSendQueue` is also available as a standalone transport-neutral
primitive. Its sender must represent one ordered write operation. Discarding
pending frames does not cancel a platform write that has already started. The handshake message kinds and payload
fields are a protocol contract: servers must implement the same contract
before clients enable this session mode.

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
Focused package tests: `test/alhambra_network_test.dart` and
`test/sse_frame_parser_test.dart`. These validate the pure-Dart contracts and
test doubles; they do not verify a live backend, TLS configuration, DNS,
native platform behavior or a concrete transport.
