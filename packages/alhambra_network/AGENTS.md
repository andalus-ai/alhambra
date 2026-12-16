# alhambra_network package rules

These rules apply to `packages/alhambra_network/**`.

- Keep this package pure Dart and transport/domain neutral. It owns shared network contracts and protocol-level primitives, not product-specific workflows.
- Keep HTTP client implementations in adapter packages such as `alhambra_network_dio`; do not add Dio, Flutter, or platform dependencies here without an explicit architecture review.
- Keep SSE frame parsing beside the `SseClient` contract. Do not duplicate parsers in feature packages.
- The SSE parser consumes decoded lines only. Concrete transports own byte decoding, HTTP status and content-type validation, cancellation, stream resource cleanup and auth-header propagation.
- Reconnection, token refresh, connectivity scheduling, jitter and endpoint authorization remain host responsibilities unless a separately reviewed shared network lifecycle capability is introduced.
- Never treat an SSE event ID or payload as an authorization credential or as an authoritative domain cursor. Domain consumers must reconcile through their durable source of truth.
- Add protocol-focused tests for comments, field parsing, multiline data, persistent IDs, malformed IDs and end-of-stream behavior. Do not claim formatter/analyzer/test success without CI evidence.