# alhambra_network_dio package rules

These rules apply to `packages/alhambra_network_dio/**`.

- Implement the public, transport-neutral contracts from `alhambra_network`; do not fork their models or protocol parsers.
- Reuse one injected Dio instance when the host needs shared interceptors, certificate policy, proxy configuration or test adapters. The owner of an injected Dio instance remains responsible for closing it.
- Long-lived SSE requests must use streaming response mode, validate HTTP status and `text/event-stream`, decode UTF-8 incrementally, and cancel the request when the returned subscription is cancelled.
- Never log or include authorization headers, cookies, query credentials or raw request options in transport exceptions.
- The host supplies fresh auth headers and owns token refresh, reconnect/backoff/jitter, connectivity scheduling and authorization revocation.
- Do not treat SSE IDs or payloads as domain cursors or authorization. Consumers reconcile through their durable source of truth.
- Test status/content-type rejection, header propagation, stream parsing, end-of-stream flush, cancellation and cleanup. Do not claim checks passed without CI evidence.