# Realtime Core Foundation RT-02

Status: **implemented in source; validation pending CI**
Canonical owner: `packages/alhambra_network`
Depends on: [Realtime Protocol Contract RT-01](../REALTIME_PROTOCOL_CONTRACT_RT01.md)

## Reuse decision

RT-02 extends the existing `alhambra_network` package. Repository inspection found that this package already owns pure-Dart network contracts and exports a minimal `WebSocketClient` event contract and an SSE contract/parser. The optional `alhambra_network_dio` package owns concrete Dio HTTP/SSE transport behavior.

No new package or second networking stack is introduced. The existing WebSocket contract remains a low-level transport seam; it is not represented as a production adapter or full realtime runtime.

## Delivered contracts

| API | Responsibility | Explicit limitation |
|---|---|---|
| `RealtimeMessage` | Versioned envelope with message, correlation, causation, schema, sequence and extension metadata | Does not validate capability-specific payload schemas |
| `RealtimeMessageCodec` | Transport-neutral encode/decode contract | Does not negotiate with a server |
| `JsonRealtimeMessageCodec` | JSON codec for protocol version 1 | Rejects unsupported versions; no forward-major compatibility |
| `RealtimeProtocolException` | Stable safe error code and message | Does not expose infrastructure diagnostics |
| `RealtimeDispatcher` | Sequential in-process dispatch by stable message kind | Not a durable event bus; no retries or persistence |
| `RealtimeSubscriptionRegistry` | Tracks local subscription intent by opaque ID | Does not authorize, send remote subscribe commands or restore after reconnect |

All APIs are exported through `package:alhambra_network/alhambra_network.dart`.

## Security and ownership

- The envelope intentionally has no authoritative principal or tenant field.
- Payload and extension values are untrusted data; neither establishes authorization.
- The host authenticates the connection and supplies trusted scope to backend/transport integration.
- Server-side authorization is required for every remote subscription and publication.
- Sequence values are opaque metadata, not client-generated cursors or proof of durable delivery.
- The dispatcher is in-process and sequential. Hosts must bound handler work and surface failures.
- Local subscription intent must only be restored after reconnect and fresh server authorization.

## Tests added

`packages/alhambra_network/test/realtime_protocol_test.dart` covers:

- JSON envelope round-trip and metadata preservation;
- opaque sequence preservation;
- unsupported protocol version rejection;
- malformed envelope rejection without echoing payload content;
- constructor validation;
- deterministic handler ordering and idempotent disposer;
- unknown message-kind rejection and dispatcher disposal;
- subscription add/list/remove, ID conflict and disposal.

These tests have been authored but are not reported as passing until CI executes them.

## Not delivered in RT-02

- WebSocket implementation/adapter;
- connection lifecycle state machine and version handshake;
- heartbeat, reconnect/backoff and credential refresh;
- remote subscription protocol and authorization bridge;
- acknowledgement, replay, durable cursor or outbox integration;
- bounded transport queues/backpressure implementation;
- SSE/polling protocol adapters;
- mobile/desktop/web platform verification.

Those remain later milestones. Do not infer these capabilities from the contracts added here.

## Validation and acceptance

Run from `packages/alhambra_network`:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

Also run the repository package catalog and dependency architecture checks when the package boundary or registry changes. RT-02 does not add a package or dependency edge. Platform and live-server claims require separate adapter/host integration evidence.
