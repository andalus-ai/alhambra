# alhambra_network package rules

These rules apply to `packages/alhambra_network/**`.

- Keep this package pure Dart and transport/domain neutral. It owns shared network contracts and protocol-level primitives, not product-specific workflows.
- Keep HTTP client implementations in adapter packages such as `alhambra_network_dio`; do not add Dio, Flutter, or platform dependencies here without an explicit architecture review.
- Keep realtime envelopes, codecs, protocol errors, dispatch and local subscription-intent contracts in this package; extend these canonical owners rather than creating parallel realtime packages.
- The protocol codec validates envelope shape and supported version but does not authorize messages or trust tenant/principal values from payloads.
- The dispatcher is an in-process routing primitive, not a durable event bus; handlers must be bounded and failures must be surfaced to the transport/host.
- The subscription registry records local intent only. Server authorization, remote subscribe/unsubscribe, reconnect restoration and cursor validity remain host/backend responsibilities.
- Keep SSE frame parsing beside the `SseClient` contract. Do not duplicate parsers in feature packages.
- The SSE parser consumes decoded lines only. Concrete transports own byte decoding, HTTP status and content-type validation, cancellation, stream resource cleanup and auth-header propagation.
- Reconnection, token refresh, connectivity scheduling, jitter and endpoint authorization remain host responsibilities unless a separately reviewed shared network lifecycle capability is introduced.
- Never treat an SSE event ID or payload as an authorization credential or as an authoritative domain cursor. Domain consumers must reconcile through their durable source of truth.
- Add protocol-focused tests for comments, field parsing, multiline data, persistent IDs, malformed IDs and end-of-stream behavior. Do not claim formatter/analyzer/test success without CI evidence.\n- Concrete WebSocket platform bindings must implement the injected `WebSocketConnector`/`WebSocketConnection` contracts; keep `alhambra_network` free of `dart:io`, browser, Flutter and plugin imports.\n- Do not put credentials in WebSocket URL query parameters. Hosts pass short-lived authorization headers through the connector boundary and own refresh/session policy.\n- `WebSocketTransportClient` is a connection/frame adapter, not a reliable messaging layer: no automatic reconnect, replay, heartbeat, acknowledgements or exactly-once guarantees. Add those only as separately specified capabilities with explicit lifecycle and test contracts.\n- Verify native and browser connector implementations independently; pure-Dart contract tests do not prove platform handshake, TLS, proxy or browser-origin behavior.\n

- `RealtimeSessionClient` owns session negotiation and liveness above `WebSocketClient`; a connected socket is not a ready protocol session.
- Preserve the versioned `system.hello`/`system.ready` handshake and `system.ping`/`system.pong` correlation contract. Never allow application sends before the server selects a supported protocol version.
- Heartbeat deadlines are failure detection, not proof of server health or delivery. Do not automatically replay commands or infer message delivery from a pong.
- Server and client implementations must agree on the handshake payload before enabling negotiated sessions. Keep tenant/principal authorization and credential refresh in the trusted host/backend boundary.
- Test handshake timeout, unsupported version, early application sends, liveness timeout, and deterministic cleanup. Do not claim runtime/platform verification from fake-socket tests.

- `RealtimeSessionClient` must bound outbound queued frames and inbound frame bytes. Queue capacity includes the active write; overflow is explicit and must never silently drop accepted commands.
- A failed ordered write invalidates later queued writes on that connection; reject them rather than continuing under an uncertain delivery order. Do not describe local send completion as server acknowledgement.
- Keep queue limits configurable and test UTF-8 byte accounting, saturation, FIFO serialization, write failure, pending cancellation and disposal. The session remains transport-neutral and must not add automatic replay.

- `RealtimeReconnectManager` is an optional transport-neutral lifecycle coordinator, not a platform connectivity service. Inject a factory that creates a fresh session/socket for every attempt.
- Retry only within an explicit budget and use capped exponential backoff with full jitter. Hosts own permanent/transient error classification and may inject connectivity gating.
- Stop/dispose must invalidate stale generations and cancel scheduled retry waits. Never let callbacks from an old session mutate the current lifecycle.
- Reconnection performs a fresh protocol handshake only. Never replay business commands, infer delivery, refresh credentials implicitly, or restore domain subscriptions inside the network package.
- Test retry budgets, permanent-error classification, fresh-session creation, cancellation and post-ready failure recovery. Fake-socket tests do not establish native/browser transport conformance.

- `RealtimeSubscriptionCoordinator` coordinates local desired intent with a ready session using explicit server acknowledgements. Call `attach` only after a fresh session handshake; it restores desired subscriptions and requires matching request/subscription/operation acknowledgement fields.
- Preserve desired intent on detach and on rejected/timeout subscribe. Remove desired intent after acknowledged unsubscribe, or immediately while detached. Only forward events for subscriptions acknowledged on the current session.
- The coordinator delegates event classification and checkpoint commits to the canonical injected `RealtimeEventCheckpointTracker`; do not add a second checkpoint store or duplicate ordering state. Consumers call `RealtimeSubscriptionEvent.commit()` only after processing, or `RealtimeSubscriptionGap.commitAfterGapRecovery()` after reconciliation.
- Treat selectors and subscription IDs as untrusted data, not authorization. Server-side authorization and tenant scoping are mandatory. Resume is opt-in and only allowed against an RT-09-conformant backend.
- Fence queued subscription operations by session generation; fail pending acknowledgements on session loss and ignore stale or mismatched acknowledgements.


- `RealtimeEventCheckpointTracker` classifies server-issued integer sequences per subscription. Sequence scope, monotonicity, reset behavior and cursor retention are server protocol responsibilities; never infer a global order across subscriptions.
- Receiving/classifying an event must not advance a checkpoint. Consumers commit only after successful processing; duplicate/stale events do not advance state.
- Surface sequence gaps explicitly. Do not silently skip or commit across a gap; only allow explicit gap-recovery commit after the consumer has reconciled via backfill or an authoritative snapshot.
- `RealtimeSubscriptionCheckpointStore` implementations must atomically replace a subscription checkpoint. Application side effects and checkpoint persistence are not automatically one transaction; consumers own idempotency or inbox/outbox/transaction strategy.
- Do not enable resume or claim durable replay unless the selected backend implements and passes the versioned RT-09 server contract, including retention, sequence continuity, authorization and replay-to-live handoff.
- Realtime subscription event sequence numbers are positive integers scoped to one subscription; never infer a global order across subscriptions.
- Suppress events at or below the consumer-committed checkpoint. Report forward gaps separately and do not forward them as normal events until missing positions are recovered by an explicit server contract.
- Receiving or delivering an event must never advance a checkpoint. Advance only through explicit consumer commit after successful processing; persist before updating in-memory state.
- Checkpoint stores are injected, database-neutral contracts. Durable implementations must provide atomic monotonic saves and define crash consistency. The default in-memory store is not durable.
- Send the versioned nested resume position only when the host explicitly enables server-resume support. The server must authorize, retain and replay events under RT-09; client resume metadata alone is not a durability guarantee.

- The RT-09 server subscription contract is specified in `Docs/architecture/REALTIME_SERVER_SUBSCRIPTION_CONTRACT_RT09.md`; keep the package's wire DTOs and documentation aligned with that canonical contract.
- Server sequence assignment is durable, contiguous and scoped to one logical subscription stream. Sequence allocation and event append must be atomic; do not order by timestamps or reset a stream on reconnect.
- Resume requests carry only the last consumer-committed sequence and an opaque cursor. Cursors are not credentials; backend authorization always derives principal and tenant from the authenticated connection.
- Replay must use a fixed high-water mark and an explicit replay-complete barrier before buffered live events are flushed. Never interleave live events ahead of replay or silently skip expired retention.
- Servers must return explicit cursor-expired, cursor-invalid, unsupported or retention-gap outcomes. Do not silently downgrade a requested replay to live-only delivery.
- Do not enable resume in a host until its backend passes the RT-09 replay, retention, tenant-isolation and replay-to-live handoff conformance scenarios.


- Keep the RT-10 conformance API in the separate
  `alhambra_network_testing.dart` entrypoint; never export test-support APIs
  from the production barrel.
- Backend conformance adapters must exercise real durable append, rollback,
  authenticated tenant authorization, retention and replay components. A
  deterministic fake validates the harness only and is not production
  conformance evidence.
- Preserve the RT-09 replay pause contract: replayStarted completes only after
  authorization, live buffering registration and high-water capture; release
  replay only after a concurrent live append is committed.
- Run shared RT-10 scenarios plus backend-specific concurrency, revocation,
  cursor-scope, retention-leakage, cancellation and resource-quota tests before
  enabling resume. Do not add Numou dependencies to this package.
