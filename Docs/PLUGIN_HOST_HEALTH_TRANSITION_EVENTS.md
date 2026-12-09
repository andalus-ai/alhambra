# Plugin Host Health Transition Events

The optional `alhambra_plugin_host_services` package provides
`PluginHostHealthTransitionPublisher`, which compares host health snapshots
and publishes `PluginHostHealthChangedEvent` through the existing generic
`EventBus`.

## Transition semantics

- The first snapshot establishes a baseline and emits no event.
- A later snapshot emits an event only when semantic health state changes.
- Capture timestamps and human-readable summaries are not part of transition
  identity. Lifecycle state, liveness, readiness, aggregate status, plugin
  requirement/state/status, and contributor status are.
- Plugin and contributor collections are compared by stable identifier, not
  iteration order.
- Calls are serialized in invocation order within one publisher instance.
- The sequence is monotonic only within that process-local publisher instance.

## Delivery and failure semantics

The publisher awaits the host-provided `EventBus.publish` call before advancing
its previous-state baseline or sequence. If publication fails, the operation
fails and the next observation compares against the last successfully
published state. This permits a later observation to retry the current
transition, but intermediate states may be coalesced if several observations
arrive before a successful publish.

This is not a durable outbox, exactly-once delivery, cross-process ordering,
or replay mechanism. The EventBus implementation defines its own delivery
behavior. In-memory broadcast subscribers, for example, receive only events
while subscribed.

The publisher does not close the EventBus; the host owns its lifecycle.
Calling `close()` stops new observations and waits for already queued work.

## Usage

```dart
final publisher = PluginHostHealthTransitionPublisher(
  eventBus: eventBus,
  eventIdGenerator: () => idGenerator.next(),
);

final snapshot = await healthMonitor.snapshot();
await publisher.observe(snapshot);

// On host shutdown:
await publisher.close();
// The host closes eventBus separately.
```

Supply event IDs from the host's chosen identifier source. The publisher does
not assume a global ID format or tenancy model.

## Boundaries

This adapter does not poll, schedule, persist baselines, emit events on every
sample, add transport-specific metadata, or implement retry timers. Hosts
decide sampling cadence, tenant/correlation metadata policy, durable delivery,
and shutdown deadlines.
