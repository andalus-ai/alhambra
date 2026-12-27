# Realtime Reconnection — RT-06

## Scope

RT-06 adds a transport-neutral reconnection coordinator above
`RealtimeSessionClient`. It creates a fresh session for every connection
attempt and relies on the existing session handshake before declaring ready.

## Contract

- A successful socket connection is not success; the protocol handshake must
  complete before the manager enters `ready`.
- Each attempt is created by the injected `RealtimeSessionFactory`. The factory
  must return a new `RealtimeSessionClient` backed by a fresh socket instance.
- Retry delays use capped exponential backoff with full jitter in the range
  [0, capped delay].
- The retry budget is explicit and counts reconnect attempts after the initial
  connection attempt.
- A host may inject a connectivity gate. The core package does not depend on
  platform connectivity plugins.
- A host may inject a retry classifier. The default excludes malformed input
  and argument/configuration errors; applications should classify authentication,
  authorization and protocol negotiation failures according to their own error
  contracts.
- Stop/dispose invalidates the current generation, cancels a scheduled retry,
  and closes the active session. Late callbacks from an older generation are
  ignored.
- Unexpected failure after readiness starts a bounded recovery cycle.
- Reconnection establishes a new session only. It does not replay commands,
  restore subscriptions, refresh credentials, or guarantee message delivery.

## Host responsibilities

The host supplies fresh sockets and credentials for each session, implements
connectivity awareness if desired, classifies permanent versus transient
failures, and restores application-level subscriptions only after readiness.
Authorization and tenant/principal propagation remain trusted host/backend
responsibilities.

## Verification

Run package formatting, static analysis and tests:

```sh
dart format packages/alhambra_network/lib packages/alhambra_network/test
cd packages/alhambra_network
dart analyze
dart test
```

Pure-Dart fake-socket tests do not prove native/browser connector behavior,
TLS/proxy behavior, credential refresh, backend protocol compatibility or
durable delivery.
