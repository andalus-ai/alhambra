# Plugin Host Health Transport Contract

The optional `alhambra_plugin_host` package exposes a versioned, transport-neutral
JSON representation of `PluginHostHealthSnapshot`. It allows Flutter desktop,
server applications, diagnostics tools, and inter-process consumers to exchange
the same host health semantics without introducing an HTTP, RPC, or metrics
framework into Alhambra's plugin host.

## Codec

Use `PluginHostHealthSnapshotCodec`:

```dart
const codec = PluginHostHealthSnapshotCodec();

final snapshot = await healthMonitor.snapshot();
final jsonObject = codec.toJson(snapshot);
final jsonText = codec.encode(snapshot);

// At a receiving boundary:
final restored = codec.decode(jsonText);
```

The object includes:

- `schemaVersion`: explicit version, currently `1`.
- `capturedAt`: UTC ISO-8601 timestamp.
- `lifecycleState`, `live`, `ready`, and aggregate `status`.
- Plugin IDs, host-required/optional policy, observed runtime state, status,
  and sanitized summary.
- Contributor IDs, status, and summary.

The codec preserves list order. It rejects unsupported schema versions, unknown
enum values, malformed timestamps, and missing or incorrectly typed required
fields. It does not silently map future values to defaults because that could
change the meaning of readiness. Consumers should treat an unsupported version
as an incompatible health payload and decide explicitly whether to reject it
or use a separately versioned compatibility adapter.

## Deployment adapters

The codec is intentionally not an HTTP handler or desktop UI component.

- Flutter desktop can render the decoded snapshot in a diagnostics/status view.
- A server host can serialize it in a framework-specific endpoint, while keeping
  authentication, authorization, cache headers, timeouts, and response codes
  in the server application.
- A process supervisor or remote diagnostics agent can exchange the JSON
  payload over its chosen transport.
- Metrics adapters should publish bounded-cardinality aggregate gauges and
  counters; do not use plugin IDs, exception messages, or arbitrary summaries
  as unbounded metric labels.

The health payload may reveal plugin names, deployment topology, and internal
component state. Server hosts must protect detailed health responses and avoid
exposing them publicly without an explicit information-disclosure policy.
For public liveness endpoints, expose only the minimum signal needed by the
deployment platform.

## Relationship to alhambra_services

`alhambra_services` already provides generic `HealthService`, `HealthReport`,
and `HealthCheck` contracts. This codec does not create a second generic probe
registry or replace those service contracts. A host integration may adapt a
`PluginHostHealthSnapshot` into a generic `HealthReport` where useful, but it
must preserve the distinct `live` and `ready` signals: a single aggregate
health status is not a substitute for both liveness and readiness.

The plugin host remains the source of plugin lifecycle readiness semantics.
Generic service probes remain useful for application-level checks outside the
plugin lifecycle.

## Compatibility and limitations

- Schema version 1 is a new public wire contract; field names and enum names are
  compatibility-sensitive once external consumers adopt it.
- The codec is a snapshot serializer, not a durable event log or streaming API.
- It does not sign, encrypt, authenticate, or authorize the payload.
- It does not guarantee that the snapshot is transactionally consistent across
  plugin state and independent infrastructure contributors.
- It does not schedule probes, cache snapshots, or impose contributor timeouts.
  Those are responsibilities of the hosting application.
