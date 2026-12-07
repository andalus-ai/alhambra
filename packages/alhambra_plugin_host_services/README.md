# alhambra_plugin_host_services

Optional adapters connecting the Flutter-based plugin host to the pure-Dart
alhambra_services observability contracts.

## Health service bridge

PluginHostHealthServiceAdapter implements the existing generic HealthService.
It maps the host snapshot to ordinary HealthCheck entries without creating a
second probe registry.

Example:

    final adapter = PluginHostHealthServiceAdapter(monitor: hostHealthMonitor);
    final genericReport = await adapter.check();
    final hostReport = await adapter.checkHost();

    if (!hostReport.live || !hostReport.ready) {
      // Apply the deployment's own response policy.
    }

The generic HealthReport has one aggregate status, so it cannot replace the
separate live and ready booleans. PluginHostHealthReport keeps the original
PluginHostHealthSnapshot alongside the generic projection. Use the rich form
for orchestrator endpoints and lifecycle-aware decisions.

## Metrics

PluginHostHealthMetricsReporter publishes gauges using the existing Metrics
interface:

- alhambra.plugin_host.live and alhambra.plugin_host.ready: 0 or 1.
- alhambra.plugin_host.status: 0 healthy, 1 degraded, 2 unhealthy, with a
  bounded status label.
- alhambra.plugin_host.plugins: counts by required/optional and status.
- alhambra.plugin_host.contributors: counts by status.

Only bounded enum labels are emitted. Plugin IDs, contributor IDs, exception
messages, and tenant/user identifiers are never metric labels. Hosts decide
when and how often to call report; this package does not add a scheduler,
exporter, or polling loop.

## Dependency direction

This package depends on alhambra_plugin_host and alhambra_services. Neither
underlying package depends on this adapter. In particular, alhambra_services
remains pure Dart and has no Flutter or plugin-host dependency.

No event-bus bridge is introduced here: the current generic event bus publishes
DomainEvent values, while plugin-host health is a point-in-time projection.
A later event contract should define change detection, ordering, and delivery
semantics explicitly rather than emitting a new event on every poll.
