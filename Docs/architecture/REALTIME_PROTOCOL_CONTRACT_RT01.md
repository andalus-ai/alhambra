# Alhambra Realtime Protocol Contract RT-01

Status: **architecture contract; implementation not yet verified**
Owner: Alhambra shared infrastructure
Default integration: Numou, supplied by the application host
Primary transport: WebSocket
Fallback transports: optional SSE and polling adapters

## 1. Purpose and scope

Define a stable, transport-neutral contract for realtime communication used by independently selectable Alhambra capabilities. This document specifies protocol semantics and ownership; it does not assert that a transport package, server endpoint, Numou integration or production deployment already exists.

Realtime is a shared infrastructure capability. WebSocket is the initial bidirectional transport adapter, not the protocol itself. Domain capabilities consume typed messages and subscription APIs; they must not depend on WebSocket libraries, connection objects or provider-specific SDKs.

The application host is the composition root. It supplies trusted identity, tenant scope, authorization decisions, endpoint configuration and concrete transport adapters. Alhambra remains backend-neutral; Numou is the default host integration, not a dependency of the neutral protocol core.

## 2. Ownership and dependency boundaries

| Layer | Owns | Must not own |
|---|---|---|
| Protocol core | Envelope, message kinds, version negotiation, correlation, error taxonomy, codec contracts, delivery semantics | Flutter, sockets, HTTP clients, persistence, domain workflows |
| Transport adapter | Connect/disconnect, framing, heartbeat, transport errors, resource cleanup | Business authorization, domain state, durable event truth |
| Host integration | Endpoint/configuration, trusted principal and tenant context, credential refresh, authorization bridge, lifecycle policy | Duplicate protocol definitions |
| Capability integration | Typed subscriptions, projections and UI intents for its domain | Raw socket lifecycle or shared transport implementation |
| Backend | Authorization, durable event publication, replay/cursor policy and business truth | Client-side UI state |

Keep dependency direction acyclic: capabilities depend on protocol contracts; adapters implement those contracts; the host composes adapters and injects trusted context. The protocol core must remain pure Dart where practical and must not import Flutter, Riverpod, routing, storage plugins or a concrete networking SDK.

Before adding a package, inspect the package inventory, relationship graph, existing network packages and public exports. Reuse canonical networking and identity seams. Do not create a parallel HTTP stack, identity model, generic event bus or persistence abstraction.

## 3. Versioning and compatibility

Every connection negotiates a protocol version before application messages are accepted. The initial version identifier is `1` (wire value `1`); implementations must reject unsupported major versions with a typed protocol error and must not silently reinterpret unknown message kinds.

- Envelope fields are additive within a compatible major version.
- Removing/renaming fields, changing field meaning, changing ordering guarantees or changing acknowledgement semantics requires a major version.
- Unknown optional metadata may be ignored; unknown required features must fail closed.
- Capability payloads carry their own schema/type identifier and schema version. Protocol version and domain schema version are distinct.
- Keep golden wire fixtures for every released version and test both encode and decode compatibility.
- Do not expose Dart class names as wire identifiers.

## 4. Canonical message envelope

The initial JSON envelope uses these required fields:

| Field | Type | Meaning |
|---|---|---|
| `protocol_version` | integer | Negotiated protocol major version |
| `message_id` | string | Unique identifier for this envelope |
| `kind` | string | Protocol control/application message kind |
| `sent_at` | string | UTC RFC 3339 timestamp |
| `payload` | object or null | Kind-specific body |

Optional common fields:

| Field | Type | Meaning |
|---|---|---|
| `correlation_id` | string | Request/reply or workflow correlation |
| `causation_id` | string | Message that caused this message |
| `schema_id` | string | Stable capability-owned payload identifier |
| `schema_version` | integer | Capability payload schema version |
| `sequence` | integer or string | Server-issued ordering/replay cursor; opaque to clients |
| `extensions` | object | Namespaced, non-critical metadata only |

Illustrative message:

```json
{
  "protocol_version": 1,
  "message_id": "01JEXAMPLE0000000000000000",
  "kind": "event.publish",
  "sent_at": "2026-12-22T07:00:00Z",
  "correlation_id": "01JEXAMPLE0000000000000001",
  "schema_id": "commerce.order.status_changed",
  "schema_version": 1,
  "sequence": "opaque-server-cursor",
  "payload": {
    "order_id": "order-reference",
    "status": "ready"
  }
}
```

The example is illustrative only. IDs, tenant identifiers and business references are opaque strings; clients must not infer authorization from them. Tenant and principal identity are established by trusted connection/session context, not accepted from an untrusted payload as authority.

## 5. Message classes

Reserve protocol-level kinds under these namespaces:

- `connection.*`: hello, welcome, close and version negotiation.
- `heartbeat.*`: ping and pong.
- `subscription.*`: subscribe, subscribed, unsubscribe, unsubscribed and subscription error.
- `request.*`: request, accepted and response for bounded request/reply interactions.
- `event.*`: event delivery and optional client publication where explicitly authorized.
- `ack.*`: acknowledgement and negative acknowledgement.
- `error`: structured protocol/transport-facing error.

Capability payload identifiers use stable, namespaced identifiers (for example `commerce.order.status_changed` or `fnb.kitchen.ticket_updated`). A capability may define its own payload contract but cannot redefine reserved protocol message kinds.

## 6. Connection state machine

The transport-neutral client lifecycle is:

```text
idle -> connecting -> negotiating -> connected
  ^          |             |             |
  |          v             v             v
  +------ closed <------ failed <---- reconnecting
```

Implementations expose explicit state changes and typed terminal/retryable failures. A successful socket handshake alone does not mean the protocol is ready: version negotiation and required session establishment must complete first.

Connection lifecycle requirements:

- One owner controls each transport resource and disposes it exactly once.
- Concurrent connect attempts are coalesced or rejected deterministically.
- Disconnect cancels pending connection work and prevents late callbacks from reviving a disposed client.
- Mobile background/foreground policy is host-injected; do not assume a background socket remains alive.
- Credential refresh and re-authentication are host responsibilities exposed through narrow ports.
- No credentials, tokens or raw authorization headers appear in envelopes, logs or diagnostics.

## 7. Subscription contract

A subscription is identified by a client-generated opaque subscription ID and a server-validated selector. The selector is data, not authority. The server must authorize every subscription against the authenticated principal, tenant and resource policy.

The contract supports:

- subscribe and unsubscribe with idempotent handling;
- server confirmation or typed rejection;
- optional bounded filters expressed by capability-owned schemas;
- independent cancellation and disposal;
- subscription status and termination notifications;
- reconnect restoration only after fresh authorization.

Do not define universal channel naming rules that encode business authorization. Capability-owned selectors must be documented with their authorization requirements by the backend contract.

## 8. Delivery, acknowledgement and recovery

The protocol does not promise exactly-once delivery.

- Delivery is at-least-once only when the selected backend/adapter explicitly documents replay and acknowledgement behavior; otherwise delivery is best-effort.
- Consumers must tolerate duplicates using stable message/event IDs and idempotent handling.
- Acknowledgements mean only what the relevant capability/backend contract defines. Transport receipt is not proof of business processing or transaction commit.
- Ordering is guaranteed only within a documented stream/partition and only when sequence metadata is supplied.
- Resume cursors are opaque, server-issued and scoped to the authenticated subscription/session. Clients must not manufacture or compare cursors.
- On reconnect, re-authenticate and re-authorize before resuming. If a cursor is expired or invalid, surface a recoverable gap/reset result; do not silently claim a complete stream.
- Never automatically retry ambiguous side effects. Client-originated commands require an explicit idempotency key and a backend-defined outcome/reconciliation contract.

Durable business events remain backend-owned. Where Numou publishes from transactional state, use its durable outbox/event infrastructure. A WebSocket connection is a delivery path, not a replacement for the outbox, event log or source of truth.

## 9. Error model

Errors are structured and safe for clients. Define stable codes for at least:

- unsupported protocol version;
- malformed envelope or payload;
- authentication required/expired;
- authorization denied;
- subscription rejected/not found;
- rate limit exceeded;
- payload too large;
- resume cursor invalid/expired;
- temporary unavailable;
- internal failure.

Include a retryability classification and optional correlation ID. Do not expose stack traces, SQL, provider responses, secrets, raw tokens or internal infrastructure details. Transport adapters map transport failures into the shared taxonomy without erasing useful safe classification.

## 10. Security and resource limits

- TLS is mandatory outside explicitly isolated local test environments.
- Validate WebSocket Origin where browser clients are supported; Origin is not authentication.
- Authenticate using the host-approved secure handshake/session mechanism. Avoid long-lived credentials in query strings.
- Authorize connect, subscribe, publish and request operations server-side; deny by default.
- Enforce tenant isolation server-side. Never trust client-supplied tenant/principal IDs as proof of scope.
- Apply connection, subscription, message-rate, payload-size, idle-time and queue limits.
- Validate envelope and capability payload schemas before dispatch.
- Treat every inbound message as untrusted data.
- Define token expiry/revocation and permission-change behavior; sensitive subscriptions must be closed or re-authorized when authority changes.
- Redact message payloads and identifiers according to host privacy policy; metrics use bounded-cardinality labels.

## 11. Backpressure and performance

Adapters must expose bounded buffering and an explicit overflow policy. They must not allow an unbounded queue to grow under a slow consumer. The default policy is to apply backpressure where supported; otherwise drop only explicitly lossy notifications and surface a gap/recovery signal. Never silently drop commands, acknowledgements or durable event records.

Support cancellation, bounded concurrent dispatch and payload-size limits. Avoid one broadcast stream per widget or one connection per feature; the host should share a managed client/session where security scope permits.

## 12. Observability

Expose transport-neutral lifecycle and delivery signals: connection attempts/outcomes, reconnect count, negotiation failures, active subscription count, queue depth/overflow, message counts by bounded kind, acknowledgement latency and safe error code counts.

Do not use tenant IDs, user IDs, message IDs, resource IDs or arbitrary channel names as metric labels. Structured logs must redact credentials and sensitive payloads. Tracing may propagate correlation/causation identifiers under host policy.

## 13. Transport adapter requirements

WebSocket is the first adapter and must implement the full lifecycle, framing, heartbeat, negotiated protocol, bounded queues, cancellation, reconnect policy and safe error mapping.

SSE is optional and server-to-client only; it cannot claim bidirectional semantics. Polling is a compatibility fallback with explicit freshness/latency limits. All adapters consume the same envelope and subscription contracts where their capabilities permit. A transport must declare unsupported semantics rather than silently emulate them.

Binary codecs may be added later only with negotiated capability/version support and measured justification. JSON is the baseline interoperable encoding, not a permanent restriction.

## 14. Required conformance tests

The protocol core must provide reusable contract tests and golden fixtures for:

1. valid/invalid envelope parsing and required fields;
2. unknown optional fields and unknown required features;
3. version negotiation and unsupported versions;
4. message kind and schema version separation;
5. correlation and causation metadata preservation;
6. duplicate message handling guidance and stable identifiers;
7. sequence/cursor opacity and gap/reset outcomes;
8. typed errors and safe serialization;
9. bounded queues, overflow and cancellation;
10. lifecycle races: connect/disconnect, dispose during connect, late callbacks;
11. tenant/principal context never being promoted from untrusted payload data;
12. adapter conformance and unsupported transport semantics.

WebSocket integration tests additionally cover handshake, heartbeat timeout, reconnect, credential expiry, subscription re-authorization, rate/size limits and server disconnect. Platform claims require actual mobile, desktop and web evidence; a Dart unit test alone does not prove platform lifecycle behavior.

## 15. Implementation gates and unresolved decisions

RT-01 defines the protocol contract only. Before implementation:

- audit all registered network, identity, lifecycle and service packages plus source-only modules and consumers;
- verify whether existing networking contracts already cover connection lifecycle, cancellation, error mapping and secure configuration;
- select the canonical package owner and determine whether this belongs in an existing package or a justified new package;
- inspect the locked Flutter/Dart SDK and supported WebSocket APIs for mobile, desktop and web;
- define the Numou server handshake, authorization, subscription, replay and outbox integration against actual versioned backend contracts;
- agree on concrete ID generation, timestamp precision, heartbeat intervals, payload limits, queue bounds and retry budgets using measured host/server constraints;
- add the contract and package relationships to the package inventory and graph only after ownership and paths are verified.

No package names, endpoints, delivery guarantees, limits or production readiness are implied by this specification. Implementation begins only after these gates are evidenced.
