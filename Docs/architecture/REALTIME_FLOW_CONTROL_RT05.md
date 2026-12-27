# Realtime Flow Control RT-05

## Status

Implementation proposal delivered in this branch. Runtime verification is pending CI.

## Scope

RT-05 adds bounded client-side memory and ordered writes to the existing
`RealtimeSessionClient` without changing the RT-01 protocol envelope,
RT-02 dispatcher/registry, or RT-03 injected socket contract.

## Contract

- Outbound frames are encoded before entering `RealtimeSendQueue`.
- The queue serializes writes through one injected sender and preserves FIFO
  order for accepted frames.
- Capacity counts both queued and currently-writing frames.
- Defaults are 256 pending frames and 4 MiB of pending UTF-8 frame data.
- An individual frame larger than the byte budget is rejected.
- Overflow is explicit through `RealtimeQueueFullException`; frames are
  never silently dropped.
- A failed sender operation rejects all later waiting frames. Continuing after
  an uncertain ordered write could misrepresent the stream's delivery order.
- `discardPending` rejects frames not yet handed to the sender. It cannot
  cancel an in-flight platform write.
- Inbound text frames are checked against a configurable UTF-8 byte limit
  before JSON decoding. The default is 1 MiB.
- Queue completion means only that the injected local sender completed. It is
  not a server acknowledgement, durable delivery, or exactly-once guarantee.

## Lifecycle and security boundaries

The session discards waiting writes on close/failure. A host remains responsible
for platform-specific cancellation, connection teardown, credential refresh,
authorization and telemetry. No automatic replay or reconnect is introduced.
The protocol payload is not trusted for tenant or principal authority.

## Configuration

```dart
final session = RealtimeSessionClient(
  socket: socket,
  maxInboundFrameBytes: 1024 * 1024,
  maxOutboundPendingMessages: 256,
  maxOutboundPendingBytes: 4 * 1024 * 1024,
);
```

All limits must be positive. Applications with different frame and traffic
profiles may configure them explicitly.

## Tests

- FIFO and serialized sender behavior.
- Message-count and UTF-8 byte-budget overflow.
- In-flight write versus discarded waiting frames.
- Sender failure and rejection of later queued frames.
- Queue reuse after a failed write.
- Permanent close behavior.
- Session rejection of an oversized inbound frame.

Run from `packages/alhambra_network`:

```sh
dart format --output=none --set-exit-if-changed lib test
dart analyze
dart test
```

Pure-Dart tests do not prove native/browser handshake, TLS, proxy behavior,
backend protocol conformance, server acknowledgement, or durable delivery.
