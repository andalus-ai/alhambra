# F&B Kitchen SSE wake-up integration (M18)

## Outcome

M18 adds an optional bridge from Alhambra's generic SSE contract to the
transport-neutral Kitchen sync session. It does not add a second networking
stack or make transport payloads authoritative.

## Reuse audit

- `packages/alhambra_network` exports `SseClient`, `SseEvent`,
  `WebSocketClient` and auth-token contracts.
- `SseClient.connect(url, headers)` is the best current fit for authenticated
  server-to-client notifications because it accepts headers.
- `WebSocketClient.connect(url)` currently has no header/auth parameter, so
  it is not selected for authenticated tenant-scoped Kitchen notifications
  without a host-authenticated socket factory or a future safe API extension.
- `alhambra_network_connectivity` exposes connectivity state, but its monitor
  is device-level, not a reconnect scheduler.
- `alhambra_data` sync engine targets queued mutations and should not own
  Kitchen's append-only ticket journal replay.

## Implementation

The optional `modules/fnb/ky_kitchen_network` package provides
`SseKitchenTicketWakeupPort`, which implements
`KitchenTicketSyncWakeupPort`.

The adapter:
- receives an injected `SseClient`, endpoint, trusted scope and headers;
- accepts only HTTP(S) endpoints and rejects embedded URL credentials;
- binds the adapter to one configured trusted scope;
- maps every SSE frame to a small wake-up notification;
- ignores SSE data content for domain state and cursor advancement;
- propagates stream errors and cancellation to the host/session.

`KitchenTicketSyncSession` now accepts either the existing full event
`KitchenTicketSyncPort` or the new lightweight wake-up port. Existing callers
remain source-compatible; when both are supplied, the wake-up port is used.

## Host reconnect contract

The current `SseClient` in `alhambra_network` is an interface only; no
concrete HTTP SSE implementation was found in the audited package. Therefore
the host must supply a real implementation and own:

1. obtaining/refreshing credentials and supplying fresh headers on reconnect;
2. connecting only after authorization and stopping on logout/revocation;
3. observing connectivity/network changes;
4. scheduling bounded reconnect attempts with jitter/backoff and a maximum
   delay, without hidden timers in the Kitchen domain package;
5. invoking `session.reconnect()` after a new stream is established, so
   subscription is restored before durable replay;
6. surfacing persistent authorization failures separately from transient
   network errors.

The adapter does not automatically reconnect. This is intentional until a
concrete host-owned SSE implementation and lifecycle scheduler are selected.

## Security and correctness

- Never put bearer tokens in query strings or endpoint user-info.
- Scope is fixed at adapter construction from authorized host context.
- SSE message payloads and event IDs are untrusted transport metadata; neither
  is used to mutate tickets or advance the durable cursor.
- Cross-scope subscription requests fail before opening the stream.
- Durable replay remains tenant-scoped, ordered, bounded and checkpointed by
  M12–M16 contracts.
- At-least-once event application remains idempotent.
- Stream errors propagate to the session; the host owns reconnect policy.

## Tests

The new adapter tests cover scope binding, header propagation, wake-up mapping,
payload non-use, insecure/credential-bearing endpoint rejection and stream
error propagation. The Kitchen session retains its existing tests; new tests
cover using the wake-up-only port and cancellation behavior.

## Explicit limitation

M18 provides an adapter to the existing SSE abstraction, not a production
SSE socket implementation. Do not mark end-to-end production transport
complete until a concrete host SSE implementation, auth refresh, reconnect
scheduler and network-interruption integration tests run in the target host.
