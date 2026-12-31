# F&B Kitchen transport recovery and health visibility M33

## Decision

M33 makes notification transport health explicit without changing the durable journal as the source of truth. `KitchenTicketSyncSessionStatus` now distinguishes `disconnected` and `reconnecting` from `synchronizing` and `live`.

A transport `onError` or `onDone` moves an active session to `disconnected`. The session retains the transport error for diagnosis and does not report `live` merely because a concurrent journal replay completes. A successful reconnect establishes the replacement subscription first, then runs the existing scope-wide snapshot/checkpoint/replay reconciliation. Only a successful reconciliation with a healthy transport may return `live`.

## Retry and concurrency policy

- `reconnect()` is single-flight: concurrent callers share one future and cannot create overlapping replacement subscriptions.
- The session does not run an automatic retry loop or create timers. Retry cadence, connectivity policy and backoff remain host-owned so the domain package cannot create reconnect storms or hidden background work.
- A failed durable replay remains `failed`; reconnect is not considered successful until authoritative reconciliation completes.
- `stop()` and `dispose()` retain their existing explicit lifecycle semantics. The host remains responsible for invoking reconnect after connectivity recovery.

## Compatibility

The new enum values are additive. `isTransportConnected` exposes notification-channel health independently when a journal outcome such as a page limit takes precedence in `status`. Existing `start`, `synchronize`, `reconnect`, and transport-port signatures remain unchanged. The durable checkpoint remains trusted-scope-wide; station filtering stays in the board projection.

## Verification

Regression coverage verifies transport error visibility, concurrent reconnect single-flight behavior, and failure to report `live` when durable reconciliation fails. Flutter/Dart execution must be confirmed by CI; no local SDK result is claimed by this milestone.
