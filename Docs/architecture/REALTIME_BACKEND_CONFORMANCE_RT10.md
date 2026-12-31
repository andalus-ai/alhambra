# Realtime Backend Conformance Harness — RT-10

## Status and ownership

RT-10 adds reusable, transport-neutral conformance test support to the existing
`alhambra_network` package. The production protocol remains in
`alhambra_network.dart`; backend tests import the separate
`alhambra_network_testing.dart` entrypoint.

The backend owns durable event append, sequence allocation, authorization,
tenant isolation, retention, replay and live buffering. The harness owns
repeatable black-box scenarios and assertions over observable protocol
behavior. It does not implement a database, event log, authorization provider,
retention worker, production server or Numou adapter.

Numou is a downstream backend integration target, not a dependency of this
Alhambra package. A backend adapter implements
`RealtimeSubscriptionConformanceAdapter` against its real service and
persistence components, then runs the shared suite in that backend's test
environment.

## Reuse

Import the test-support library from backend integration tests:

```dart
import 'package:alhambra_network/alhambra_network_testing.dart';
import 'package:test/test.dart';

test('backend satisfies the Alhambra RT-09 contract', () async {
  final report = await runRealtimeSubscriptionConformance(myBackendAdapter);

  expect(
    report.failedCount,
    0,
    reason: report.cases
        .where((result) => !result.passed)
        .map((result) => '${result.name}: ${result.failure}')
        .join('\n'),
  );
});
```

The adapter is responsible for creating isolated fixtures and exposing
authenticated subscription sessions. Its `replayStarted` signal must not
complete until the server has authorized the request, registered live-event
buffering and captured the replay high-water mark. With replay paused, the
test appends a concurrent live event and releases replay to prove ordering
around the barrier.

The adapter's `appendAndRollback` operation must execute a real transaction
that is rolled back before returning. A fake that merely skips sequence
allocation tests the harness fixture, not transactional durability.

## Shared scenarios

The current suite verifies:

1. The first committed event starts at sequence 1; a rolled-back append
   consumes no sequence; the next committed append is contiguous.
2. Historical events are emitted in order, the replay-complete barrier
   identifies the captured high-water mark, and concurrent live events follow
   the barrier without overtaking replay.
3. Resume starts strictly after the last committed sequence and accepts the
   matching opaque cursor position.
4. An unsupported resume request produces an explicit `unsupported` recovery
   outcome rather than silently falling back to live-only delivery.
5. Expired retained history produces an explicit `cursor_expired` or
   `retention_gap` recovery-required result.
6. A cursor that does not match the supplied sequence is reported as
   `cursor_invalid`.
7. A caller authenticated for another tenant is denied without receiving
   event sequence or retention metadata.
8. A different principal within the same tenant is also denied without
   receiving protected stream or retention metadata.

Each scenario resets the adapter fixture. The report records each case
independently so CI can display the precise failed contract.

## Evidence and limitations

- Run the suite against the backend's actual transactional event append,
  authorization boundary, retention implementation and subscription delivery
  path.
- Keep a separate deterministic fake adapter test for validating the harness
  itself. It is not evidence that a production backend conforms.
- Run database-specific concurrency tests for simultaneous appends and
  transaction rollback; adapter isolation and the eight shared scenarios do
  not replace stress testing.
- Run security tests for revoked permissions, cross-tenant cursor reuse,
  selector authorization, retention metadata leakage and resource quotas.
- Run transport integration tests for connection loss, cancellation,
  buffer overflow and reconnect behavior.
- The harness does not prove exactly-once processing, atomicity between a
  consumer's business side effect and checkpoint commit, or durable replay
  across unrelated storage systems.
- Do not enable RT-09 resume in a host until the backend's CI runs the shared
  suite and its additional database/security tests against the deployed
  implementation.

## Next integration gate

The next backend-specific work should live in the owning Numou service.
Inspect the existing event/outbox and realtime boundaries first; reuse their
canonical persistence and authorization components. Add the adapter to the
backend's integration-test source set, run the shared suite against a real
database, and only then enable resume in a host configuration. Do not create a
second generic event log in Alhambra or a Numou-specific dependency in
`alhambra_network`.
