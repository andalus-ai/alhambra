# WebSocket Transport Adapter RT-03

Status: **adapter contract and lifecycle implementation added; CI validation pending**
Canonical owner: `packages/alhambra_network`
Depends on: RT-01 protocol contract and RT-02 realtime core.

## Reuse decision

RT-03 extends the existing `alhambra_network` package. It does not add a parallel realtime package, Flutter dependency, Dio dependency or platform import to the pure-Dart core.

## Delivered

- `WebSocketConnector`: host/platform seam for creating a socket from a `ws://` or `wss://` URI and optional headers.
- `WebSocketConnection`: minimal incoming-frame, send and close contract.
- `WebSocketTransportClient`: adapts the injected connection to the existing `WebSocketClient` event API.
- Explicit lifecycle state: disconnected, connecting, connected, closing and closed.
- URL validation, duplicate-connect protection, disconnected-send protection, event forwarding and deterministic resource teardown.
- Tests using a deterministic fake connector and connection.
- Package README and `AGENTS.md` now state the adapter boundary and security limitations.

## Security and platform boundary

The host supplies authorization headers; credentials must not be placed in URL query parameters. The package does not acquire or refresh credentials and does not infer tenant or principal authority from frames.

The connector is intentionally injected because native WebSocket implementations and browser WebSocket APIs have different capabilities. This PR does not claim that one implementation supports every platform. Native and browser connector packages/hosts must separately verify TLS, proxy, origin, header restrictions and lifecycle behavior.

## Explicitly not delivered

- protocol handshake or server version negotiation;
- heartbeat/ping scheduling and liveness deadlines;
- reconnect/backoff or connectivity orchestration;
- subscription restoration or replay;
- acknowledgements, durable delivery or exactly-once semantics;
- bounded outbound queues or application-level backpressure;
- concrete `dart:io` or browser connector implementation;
- live backend integration.

These require separate protocol and platform decisions. In particular, do not automatically retry an ambiguous command after a connection loss.

## Verification

Run from `packages/alhambra_network`:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

CI evidence is required before claiming these checks pass. Fake-connector tests validate the adapter contract only; they do not validate a real socket implementation.
