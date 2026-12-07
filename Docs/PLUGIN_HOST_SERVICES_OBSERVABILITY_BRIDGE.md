# Plugin Host Services Observability Bridge

The optional alhambra_plugin_host_services package adapts plugin-host health
snapshots to the existing generic observability contracts in alhambra_services.

## Ownership and dependency direction

- alhambra_plugin_host owns plugin lifecycle, host liveness/readiness, and
  required/optional plugin health semantics.
- alhambra_services owns generic HealthService, HealthReport, HealthCheck, and
  Metrics abstractions. It remains pure Dart.
- alhambra_plugin_host_services is an optional adapter depending on both.
  No dependency is added from either underlying package back to the adapter.

The adapter does not introduce another probe registry or health model.

## Health projection

PluginHostHealthServiceAdapter.checkHost() returns a PluginHostHealthReport
containing the authoritative host snapshot and a generic HealthReport. The
generic report includes checks for host liveness, host readiness, aggregate
host status, each configured plugin, and each infrastructure contributor.

The generic HealthReport.overall cannot encode liveness and readiness as
independent dimensions. The adapter therefore retains both booleans on the
rich result and makes check() a convenience projection for consumers that
only accept HealthService. Deployment health endpoints should use checkHost()
when they need distinct process-liveness and traffic-readiness responses.

## Metrics projection

PluginHostHealthMetricsReporter emits gauges for live, ready, aggregate
status, plugin counts grouped by required/optional and status, and contributor
counts grouped by status. Labels are limited to finite enum values. Plugin and
contributor identifiers are intentionally excluded to avoid high-cardinality
metrics and accidental disclosure.

The reporter is synchronous and stateless. The host owns scheduling, exporter
configuration, scrape integration, and metric lifecycle.

## Event delivery boundary

No health-change event is emitted by this bridge. The generic event bus
publishes DomainEvent values, but the host health monitor produces point-in-
time snapshots. A durable event contract would first need explicit semantics
for change detection, duplicate suppression, ordering, and delivery failure.
Emitting events on each poll would conflate observation with state change.

## Non-goals

This package does not add HTTP/RPC endpoints, polling, alerting, metric
exporters, persistence, distributed coordination, automatic restarts, or
recovery. Hosts remain responsible for transport security, authorization,
response codes, and operational policy.
