# Dio SSE transport (M20)

## Implementation

`DioSseClient` implements the shared `SseClient` contract in `alhambra_network_dio` and uses an injected Dio instance when supplied. It requests `text/event-stream`, validates HTTP 200 and the response media type, decodes UTF-8 incrementally, feeds lines to the canonical `SseFrameParser`, and cancels the request token when the stream subscription ends.

## Security and lifecycle

- Only HTTP(S) URLs without embedded credentials are accepted.
- Authorization headers are supplied by the host; the adapter never obtains or refreshes tokens.
- Transport exceptions expose a sanitized message and optional status code, not request headers.
- The caller owns an injected Dio instance. The adapter does not close shared clients or reconnect automatically.
- Cancellation of the returned stream cancels the underlying Dio request through the async-generator lifecycle.
- SSE event IDs are transport metadata, not authorization credentials or domain replay cursors.

## Validation and remaining work

Focused tests cover header propagation, incremental frame parsing, HTTP status/content-type rejection, URL validation and final-frame dispatch. Host-owned token refresh, reconnect/backoff/jitter, connectivity scheduling and authorization revocation remain outside this package. CI must confirm formatter, analyzer and tests; no local Dart execution is claimed.