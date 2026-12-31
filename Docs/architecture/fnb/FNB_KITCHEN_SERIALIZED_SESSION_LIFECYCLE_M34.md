# F&B Kitchen serialized sync session lifecycle M34

## Decision

M34 introduces a FIFO lifecycle gate for `start`, `stop`, `reconnect` and `dispose`. Each transition runs after the prior transition settles, and a failed transition does not poison the queue. Reconnect and disposal use internal transition methods while holding the gate, avoiding nested queue waits.

`dispose()` fences new starts and reconnects immediately, then queues transport teardown behind any transition already in progress. A start already executing is allowed to finish its in-flight idempotent durable operation; disposal then cancels subscriptions, drains recovery and leaves the session stopped. Operations submitted after disposal are rejected.

`synchronize()` remains independently coalesced with `_running`, but it now requires an active started session. Once `stop()` clears the started flag, no new external or notification-triggered recovery can begin. A recovery already registered before stop is drained before stop completes.

## Ordering guarantees

- Concurrent start/stop/reconnect/dispose requests execute in FIFO submission order.
- Concurrent reconnect calls still share one reconnect future.
- A stop submitted during start runs after start has established/drained its initial recovery; a subsequent start runs after stop completes.
- Disposal marks the session disposed synchronously before awaiting queued teardown, so callbacks are fenced and later lifecycle submissions cannot reopen the transport.
- The lifecycle queue continues after an operation fails, allowing deterministic cleanup.

## Scope

This gate coordinates one `KitchenTicketSyncSession` instance. Cross-instance coordination for the same trusted-scope checkpoint remains the responsibility of the host and durable checkpoint/snapshot adapters.

## Verification

Regression tests exercise start → stop → start while a durable apply is held open, and disposal while start is in flight with a later start queued behind it. Flutter/Dart execution must be confirmed by CI; no local SDK result is claimed.
