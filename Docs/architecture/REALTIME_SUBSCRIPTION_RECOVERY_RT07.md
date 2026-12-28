# Realtime Subscription Lifecycle — RT-07

## Purpose

RT-07 coordinates the existing local subscription-intent registry with a
negotiated realtime session. Desired intent is retained independently of a
socket/session, while remote activation is confirmed per session.

## Lifecycle

1. A host records desired subscriptions through the coordinator.
2. After a fresh `RealtimeSessionClient` handshake succeeds, the host calls
   `attach(session)`.
3. The coordinator sends a subscribe operation for every desired subscription
   and waits for an acknowledgement matching request ID, subscription ID and
   operation.
4. Only acknowledged subscriptions are considered active for event forwarding.
5. On detach/session loss, active confirmation is cleared but desired intent
   remains. On the next ready session, the host calls `attach` again.
6. Unsubscribe removes desired intent only after server acceptance. While
   detached, it removes local intent immediately because no remote session is
   available to update.

## Wire contract

Application message kinds:

- `realtime.subscription.subscribe`
- `realtime.subscription.unsubscribe`
- `realtime.subscription.ack`
- `realtime.subscription.event`

Subscribe/unsubscribe request payload:

- `request_id`: unique request correlation identifier
- `subscription_id`: opaque client-selected stable local identifier
- `selector`: capability-owned selector
- `operation`: `subscribe` or `unsubscribe`

Acknowledgement payload must echo `request_id`, `subscription_id` and
`operation`, and include boolean `accepted`; optional `error_code` provides
a stable rejection code. Mismatched or stale acknowledgements are ignored.
Subscription event payloads include `subscription_id`.

The server must authorize every selector against the authenticated principal
and tenant. The client identifier and selector are not authorization proof.
This wire contract requires coordinated server implementation; the client
package does not assume a backend already supports it.

## Reliability boundaries

- Acknowledgement timeout or rejection leaves desired subscribe intent intact
  for a later explicit attach/retry.
- Session loss fails pending operations, invalidates the session generation
  and clears per-session active confirmations.
- Detach does not delete desired subscriptions.
- No command replay, event backfill, durable cursor persistence, exactly-once
  delivery or cross-session ordering is provided.
- Domain consumers must reconcile state against their durable source of truth.
- The host owns credential refresh, server authorization and deciding when to
  call attach after reconnect readiness.

## Verification

Run from `packages/alhambra_network`:

```sh
dart format lib test
dart analyze
dart test
```

Fake-socket tests validate client contract behavior only. They do not validate
a live backend implementation, authorization policy, event retention,
cursor semantics or native/browser WebSocket behavior.
