# Plugin Host Readiness and Health

The optional `alhambra_plugin_host` package provides a read-only, point-in-time
health projection for an application composed with `PluginHostLifecycle`.

## Ownership

- The application composition root decides which plugins are required or optional.
- `PluginRuntimeHealthRegistry` remains the source of observed plugin lifecycle state.
- `PluginHostHealthMonitor` aggregates those observations with host lifecycle state
  and optional infrastructure health contributors.
- Infrastructure adapters own the actual probes for databases, provenance stores,
  message brokers, or other host resources.
- The application or deployment platform exposes the resulting snapshot through
  its chosen diagnostics or health endpoint.

No health endpoint, scheduler, probe runner, restart policy, or orchestration
integration is introduced by this package.

## Readiness model

The monitor returns:

- `live`: false only when the host lifecycle is `stopped` or `failed`.
  This is a host-object liveness signal, not proof that the operating-system
  process or event loop is responsive.
- `ready`: true only when the lifecycle is `running`, every required plugin
  is observed as `active`, and no infrastructure contributor is unhealthy.
- `status`: `healthy`, `degraded`, or `unhealthy`.

An optional plugin that is absent, failed, or degraded does not block readiness;
it changes the aggregate status to `degraded`. A required plugin that is absent,
failed, or degraded blocks readiness. A degraded infrastructure contributor
keeps readiness true but marks the host degraded. An unhealthy contributor
blocks readiness.

The default policy treats every plugin in the lifecycle's discovered manifest
set as required. Supply `PluginHostPluginPolicy` entries to override this on a
per-host basis. Required/optional status is deliberately not added to plugin
manifests because it is a deployment decision, not an intrinsic property of a
plugin.

## Infrastructure contributors

Implement `PluginHostHealthContributor` for host-owned dependencies. The
`check()` method is asynchronous so adapters can perform bounded I/O, but it
should be read-only, time-bounded, and avoid expensive deep scans. Return a
`PluginHostHealthCheck` with a stable ID, status, and sanitized summary.

Thrown exceptions are converted to unhealthy checks. Only the exception type is
included; arbitrary exception messages are excluded because they can contain
connection strings, credentials, or other sensitive values. Adapters should
still handle their own timeouts and cancellation.

Example:

```dart
final monitor = PluginHostHealthMonitor(
  lifecycle: lifecycle,
  pluginHealth: runtimeHealthRegistry,
  pluginPolicies: [
    PluginHostPluginPolicy(pluginId: 'core.persistence'),
    PluginHostPluginPolicy(
      pluginId: 'optional.search',
      requirement: PluginHostPluginRequirement.optional,
    ),
  ],
  contributors: [
    provenanceHealthContributor,
    databaseHealthContributor,
  ],
);

final health = await monitor.snapshot();
```

The same `PluginRuntimeHealthRegistry` instance should be supplied to the
startup/shutdown coordinators and the monitor. If the coordinators do not
publish observations to that registry, the host must seed or synchronize
authoritative observations through the registry before evaluating readiness.

## Snapshot and safety semantics

- The monitor reads lifecycle and plugin state; it does not mutate either.
- It never invokes plugin callbacks, retries plugins, or initiates recovery.
- Contributor checks run sequentially and each adapter is responsible for a
  bounded timeout. A slow contributor delays the complete snapshot.
- The result is point-in-time and is not transactionally consistent across
  plugin state and independent infrastructure stores.
- The monitor does not infer liveness from database availability or readiness
  from process existence.
- A `live` value from this in-process object cannot replace an external process
  watchdog or orchestrator liveness probe.
- Do not expose detailed summaries publicly without applying the host's own
  access-control and information-disclosure policy.

## Validation status

The package includes tests for lifecycle gating, required and optional plugin
policies, degraded and unhealthy infrastructure contributors, sanitized
exceptions, and duplicate IDs. These tests must be run with the repository's
supported Dart/Flutter SDK before release; adding tests does not itself prove
that they pass.
