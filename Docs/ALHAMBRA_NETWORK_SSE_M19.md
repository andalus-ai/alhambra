# Alhambra Network SSE frame parsing (M19)

## Scope

M19 adds an incremental, transport-neutral parser for the Server-Sent Events line format to the canonical `alhambra_network` package.

## Behavior

- Parses `data`, `event` and `id` fields.
- Joins multiple data lines with newline characters.
- Removes at most one optional leading space after a field separator.
- Ignores comments and unknown fields.
- Persists the last valid event ID across dispatched frames.
- Ignores an ID field containing NUL.
- Dispatches a pending final frame when the stream closes.
- Leaves retry/backoff policy to the host.

## Boundaries and remaining work

This parser does not open HTTP connections, decode byte streams, validate response status/content type, refresh credentials, reconnect, or manage connectivity. The existing `SseClient` remains the transport contract. M20 should implement a concrete streaming transport by reusing the canonical network adapter stack and must test cancellation, HTTP failures, auth header propagation, and resource cleanup. Kitchen continues to consume wake-up-only notifications and recover authoritative ticket state from its durable journal.

## Validation

Focused parser tests are added. No local Dart/Flutter execution is claimed; CI must provide formatter, analyzer and test evidence before merge.