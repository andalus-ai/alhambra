# Realtime Session Handshake and Liveness RT-04

Status: **implementation added; CI validation pending**
Canonical owner: `packages/alhambra_network`
Depends on: RT-01 protocol contract, RT-02 core, RT-03 WebSocket adapter.

## Why a session layer exists

A successful WebSocket handshake proves only that a transport connection was opened. It does not prove that the peer supports the Alhambra realtime protocol. Application traffic must remain gated until a protocol version is negotiated.

## Handshake contract

1. The client opens the injected `WebSocketClient`.
2. On `WebSocketConnected`, it sends a versioned `system.hello` envelope with `supported_protocol_versions`.
3. The server selects one supported version in a `system.ready` envelope with `protocol_version`.
4. The client enters `ready` only when the selected version is supported.
5. A malformed response, unexpected message, unsupported version, socket failure or handshake deadline fails the session and closes the transport.

Application sends are rejected before the session reaches `ready`. The `system.*` namespace is reserved for protocol control messages.

## Liveness contract

- Client heartbeat uses `system.ping` and matching `system.pong` messages with an opaque `ping_id`.
- Only a matching pong clears the outstanding heartbeat deadline.
- Server-initiated ping messages are answered with a pong carrying the same ID.
- A missed heartbeat deadline fails the session.
- Set `heartbeatInterval: Duration.zero` to disable client-scheduled heartbeat when another layer owns liveness.

Heartbeat is failure detection only. It does not establish delivery, command completion, server health beyond the connection path, or exactly-once semantics.

## Delivered

- `RealtimeSessionClient` with explicit disconnected/connecting/negotiating/ready/closing/closed/failed states.
- Protocol-version handshake and configurable handshake deadline.
- Application send gating and reserved system message handling.
- Client and server ping/pong handling with configurable liveness deadlines.
- Deterministic fake-socket tests for readiness, early sends, unsupported versions, timeout, ping response and application message forwarding.
- Public barrel export and package ownership/documentation updates.

## Boundaries and rollout

The server must implement the same message kinds and payload fields before clients use this session mode. No server-side compatibility is implied by this client implementation.

RT-04 does not add reconnect/backoff, credential refresh, subscription restoration, replay, acknowledgements, durable outbox, application backpressure or concrete platform connectors. Those remain separate milestones. In particular, a failed session must not automatically retry an ambiguous application command.

## Verification

Run from `packages/alhambra_network`:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

CI evidence is required before claiming these checks pass. Fake-socket tests validate the session state machine, not a live server or native/browser transport.
