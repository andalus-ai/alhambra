import 'dart:async';

/// A backend-owned subscription stream used by the RT-09 conformance suite.
///
/// The identifiers are test fixture inputs, not claims about the backend's
/// internal storage schema.
final class RealtimeSubscriptionConformanceScope {
  const RealtimeSubscriptionConformanceScope({
    required this.tenantId,
    required this.principalId,
    required this.subscriptionId,
    required this.selector,
  });

  final String tenantId;
  final String principalId;
  final String subscriptionId;
  final String selector;
}

/// An event returned by a conformance adapter after a committed append.
final class RealtimeSubscriptionConformanceEvent {
  const RealtimeSubscriptionConformanceEvent({
    required this.sequence,
    this.cursor,
  });

  final int sequence;
  final String? cursor;
}

final class RealtimeSubscriptionConformanceRequest {
  const RealtimeSubscriptionConformanceRequest({
    required this.authenticatedTenantId,
    required this.authenticatedPrincipalId,
    required this.subscriptionId,
    required this.selector,
    this.afterSequence,
    this.cursor,
  });

  /// Identity derived from the authenticated test connection, never payload.
  final String authenticatedTenantId;
  final String authenticatedPrincipalId;
  final String subscriptionId;
  final String selector;
  final int? afterSequence;
  final String? cursor;
}

enum RealtimeSubscriptionConformanceFrameType {
  event,
  replayComplete,
  recoveryRequired,
  rejected,
}

/// Minimal observable server frame needed by the shared conformance suite.
final class RealtimeSubscriptionConformanceFrame {
  const RealtimeSubscriptionConformanceFrame({
    required this.type,
    this.sequence,
    this.replayedThroughSequence,
    this.streamHeadSequence,
    this.recoveryStatus,
    this.errorCode,
  });

  final RealtimeSubscriptionConformanceFrameType type;
  final int? sequence;
  final int? replayedThroughSequence;
  final int? streamHeadSequence;
  final String? recoveryStatus;
  final String? errorCode;
}

/// A controlled recovery attempt. [replayStarted] must complete only after the
/// server has authorized the request, registered live buffering and captured
/// the fixed replay high-water mark. When paused, [releaseReplay] resumes
/// replay and the replay-to-live handoff deterministically.
abstract interface class RealtimeSubscriptionConformanceSession {
  Future<void> get replayStarted;
  Stream<RealtimeSubscriptionConformanceFrame> get frames;
  Future<void> releaseReplay();
  Future<void> cancel();
}

/// Adapter implemented by a backend's integration-test fixture.
///
/// Implementations must exercise the real authorization, durable append,
/// retention and replay components. An in-memory fake is useful for testing
/// the harness itself, but is not production conformance evidence.
abstract interface class RealtimeSubscriptionConformanceAdapter {
  Future<void> reset();

  Future<void> createStream(RealtimeSubscriptionConformanceScope scope);

  Future<RealtimeSubscriptionConformanceEvent> append({
    required RealtimeSubscriptionConformanceScope scope,
    required String payload,
  });

  /// Execute an append inside a transaction that is deliberately rolled back.
  /// The operation must return only after rollback has completed.
  Future<void> appendAndRollback({
    required RealtimeSubscriptionConformanceScope scope,
    required String payload,
  });

  /// Retain events at or after [earliestAvailableSequence].
  Future<void> setRetentionFloor({
    required RealtimeSubscriptionConformanceScope scope,
    required int earliestAvailableSequence,
  });

  /// Configure whether this fixture/backend supports resume for the stream.
  Future<void> setResumeSupported({required bool supported});

  /// Start an authenticated subscription. With [pauseReplay], the adapter
  /// must pause after capturing the replay high-water mark and enabling live
  /// buffering, until the returned session's releaseReplay() is called.
  Future<RealtimeSubscriptionConformanceSession> subscribe(
    RealtimeSubscriptionConformanceRequest request, {
    bool pauseReplay = false,
  });
}

final class RealtimeSubscriptionConformanceCaseResult {
  const RealtimeSubscriptionConformanceCaseResult({
    required this.name,
    required this.passed,
    this.failure,
  });

  final String name;
  final bool passed;
  final String? failure;
}

final class RealtimeSubscriptionConformanceReport {
  const RealtimeSubscriptionConformanceReport(this.cases);

  final List<RealtimeSubscriptionConformanceCaseResult> cases;

  bool get passed => cases.every((result) => result.passed);

  int get passedCount => cases.where((result) => result.passed).length;

  int get failedCount => cases.length - passedCount;
}

/// Runs deterministic black-box checks against a backend adapter.
///
/// The adapter must be connected to the implementation under test, not a
/// protocol mock. Each scenario resets its fixture so that sequence and
/// retention assertions are isolated. The returned report can be asserted in
/// any test framework without adding a dependency on that framework here.
Future<RealtimeSubscriptionConformanceReport>
    runRealtimeSubscriptionConformance(
  RealtimeSubscriptionConformanceAdapter adapter, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final results = <RealtimeSubscriptionConformanceCaseResult>[];

  Future<void> runCase(String name, Future<void> Function() body) async {
    try {
      await body().timeout(timeout);
      results.add(RealtimeSubscriptionConformanceCaseResult(
        name: name,
        passed: true,
      ));
    } catch (error) {
      results.add(RealtimeSubscriptionConformanceCaseResult(
        name: name,
        passed: false,
        failure: error.toString(),
      ));
    }
  }

  const scope = RealtimeSubscriptionConformanceScope(
    tenantId: 'tenant-a',
    principalId: 'principal-a',
    subscriptionId: 'orders-a',
    selector: 'orders',
  );

  RealtimeSubscriptionConformanceRequest request({
    int? afterSequence,
    String? cursor,
    String? tenantId,
    String? principalId,
  }) =>
      RealtimeSubscriptionConformanceRequest(
        authenticatedTenantId: tenantId ?? scope.tenantId,
        authenticatedPrincipalId: principalId ?? scope.principalId,
        subscriptionId: scope.subscriptionId,
        selector: scope.selector,
        afterSequence: afterSequence,
        cursor: cursor,
      );

  Future<RealtimeSubscriptionConformanceFrame> firstFrame(
    RealtimeSubscriptionConformanceSession session,
  ) async {
    final completer = Completer<RealtimeSubscriptionConformanceFrame>();
    late final StreamSubscription<RealtimeSubscriptionConformanceFrame>
        subscription;
    subscription = session.frames.listen(
      (frame) {
        if (!completer.isCompleted) completer.complete(frame);
      },
      onError: (Object error, StackTrace stack) {
        if (!completer.isCompleted) completer.completeError(error, stack);
      },
      onDone: () {
        if (!completer.isCompleted) {
          completer.completeError(StateError('Session ended without a frame.'));
        }
      },
    );
    try {
      return await completer.future.timeout(timeout);
    } finally {
      await subscription.cancel();
    }
  }

  await runCase('committed sequence is contiguous and rollback consumes none',
      () async {
    await adapter.reset();
    await adapter.createStream(scope);
    final first = await adapter.append(scope: scope, payload: 'one');
    if (first.sequence != 1) {
      throw StateError('First committed sequence must be 1; got ${first.sequence}.');
    }
    await adapter.appendAndRollback(scope: scope, payload: 'rolled-back');
    final second = await adapter.append(scope: scope, payload: 'two');
    if (second.sequence != 2) {
      throw StateError(
        'Rolled-back append consumed a sequence or sequence is not contiguous: ${second.sequence}.',
      );
    }
  });

  await runCase('replay barrier precedes buffered live events', () async {
    await adapter.reset();
    await adapter.createStream(scope);
    await adapter.append(scope: scope, payload: 'one');
    await adapter.append(scope: scope, payload: 'two');

    final session = await adapter.subscribe(
      request(afterSequence: 0),
      pauseReplay: true,
    );
    final frames = <RealtimeSubscriptionConformanceFrame>[];
    final completed = Completer<void>();
    final subscription = session.frames.listen((frame) {
      frames.add(frame);
      if (frame.type == RealtimeSubscriptionConformanceFrameType.event &&
          frame.sequence == 3 &&
          !completed.isCompleted) {
        completed.complete();
      }
    });
    try {
      await session.replayStarted.timeout(timeout);
      final live = await adapter.append(scope: scope, payload: 'three');
      if (live.sequence != 3) {
        throw StateError('Expected concurrent live event sequence 3.');
      }
      await session.releaseReplay();
      await completed.future.timeout(timeout);
      final types = frames.map((frame) => frame.type).toList();
      final expected = [
        RealtimeSubscriptionConformanceFrameType.event,
        RealtimeSubscriptionConformanceFrameType.event,
        RealtimeSubscriptionConformanceFrameType.replayComplete,
        RealtimeSubscriptionConformanceFrameType.event,
      ];
      if (types.length != expected.length ||
          !List.generate(expected.length, (i) => types[i] == expected[i])
              .every((matches) => matches)) {
        throw StateError('Replay/live order was not event, event, barrier, live.');
      }
      final barrier = frames[2];
      if (barrier.replayedThroughSequence != 2 ||
          barrier.streamHeadSequence != 2) {
        throw StateError('Replay barrier did not identify captured high-water mark 2.');
      }
      if (frames[0].sequence != 1 ||
          frames[1].sequence != 2 ||
          frames[3].sequence != 3) {
        throw StateError('Replay/live sequence order was not contiguous.');
      }
    } finally {
      await subscription.cancel();
      await session.cancel();
    }
  });

  await runCase('resume starts strictly after the committed position', () async {
    await adapter.reset();
    await adapter.createStream(scope);
    final checkpoint = await adapter.append(scope: scope, payload: 'one');
    await adapter.append(scope: scope, payload: 'two');
    final session = await adapter.subscribe(
      request(
        afterSequence: checkpoint.sequence,
        cursor: checkpoint.cursor,
      ),
    );
    final frames = <RealtimeSubscriptionConformanceFrame>[];
    final barrier = Completer<void>();
    final subscription = session.frames.listen((frame) {
      frames.add(frame);
      if (frame.type == RealtimeSubscriptionConformanceFrameType.replayComplete &&
          !barrier.isCompleted) {
        barrier.complete();
      }
    });
    try {
      await barrier.future.timeout(timeout);
      if (frames.length != 2 ||
          frames[0].type != RealtimeSubscriptionConformanceFrameType.event ||
          frames[0].sequence != 2 ||
          frames[1].type != RealtimeSubscriptionConformanceFrameType.replayComplete ||
          frames[1].replayedThroughSequence != 2 ||
          frames[1].streamHeadSequence != 2) {
        throw StateError('Resume did not continue exactly after the committed position.');
      }
    } finally {
      await subscription.cancel();
      await session.cancel();
    }
  });

  await runCase('unsupported resume is explicit and never downgraded', () async {
    await adapter.reset();
    await adapter.createStream(scope);
    await adapter.setResumeSupported(supported: false);
    final session = await adapter.subscribe(request(afterSequence: 0));
    try {
      final frame = await firstFrame(session);
      if (frame.type != RealtimeSubscriptionConformanceFrameType.recoveryRequired ||
          frame.recoveryStatus != 'unsupported') {
        throw StateError('Unsupported resume was silently downgraded or misreported.');
      }
    } finally {
      await session.cancel();
    }
  });

  await runCase('expired retention returns explicit recovery-required', () async {
    await adapter.reset();
    await adapter.createStream(scope);
    await adapter.append(scope: scope, payload: 'one');
    await adapter.append(scope: scope, payload: 'two');
    await adapter.setRetentionFloor(
      scope: scope,
      earliestAvailableSequence: 3,
    );
    final session = await adapter.subscribe(request(afterSequence: 0));
    try {
      final frame = await firstFrame(session);
      if (frame.type != RealtimeSubscriptionConformanceFrameType.recoveryRequired ||
          (frame.recoveryStatus != 'cursor_expired' &&
              frame.recoveryStatus != 'retention_gap')) {
        throw StateError('Expired history was not reported explicitly.');
      }
    } finally {
      await session.cancel();
    }
  });

  await runCase('invalid cursor is rejected explicitly', () async {
    await adapter.reset();
    await adapter.createStream(scope);
    final committed = await adapter.append(scope: scope, payload: 'one');
    final session = await adapter.subscribe(
      request(
        afterSequence: committed.sequence,
        cursor: 'mismatched-${committed.sequence}',
      ),
    );
    try {
      final frame = await firstFrame(session);
      if (frame.type != RealtimeSubscriptionConformanceFrameType.recoveryRequired ||
          frame.recoveryStatus != 'cursor_invalid') {
        throw StateError('Invalid cursor was not reported as cursor_invalid.');
      }
    } finally {
      await session.cancel();
    }
  });

  await runCase('authenticated tenant mismatch is denied without data', () async {
    await adapter.reset();
    await adapter.createStream(scope);
    await adapter.append(scope: scope, payload: 'private');
    final session = await adapter.subscribe(
      request(afterSequence: 0, tenantId: 'tenant-b', principalId: 'principal-b'),
    );
    try {
      final frame = await firstFrame(session);
      if (frame.type != RealtimeSubscriptionConformanceFrameType.rejected) {
        throw StateError('Cross-tenant subscription was not rejected.');
      }
      if (frame.errorCode == null) {
        throw StateError('Unauthorized subscription did not return an explicit rejection.');
      }
      if (frame.sequence != null ||
          frame.recoveryStatus != null ||
          frame.replayedThroughSequence != null) {
        throw StateError('Unauthorized response disclosed stream or retention metadata.');
      }
    } finally {
      await session.cancel();
    }
  });

  await runCase('authenticated principal mismatch is denied without data', () async {
    await adapter.reset();
    await adapter.createStream(scope);
    await adapter.append(scope: scope, payload: 'private');
    final session = await adapter.subscribe(
      request(afterSequence: 0, principalId: 'principal-b'),
    );
    try {
      final frame = await firstFrame(session);
      if (frame.type != RealtimeSubscriptionConformanceFrameType.rejected) {
        throw StateError('Cross-principal subscription was not rejected.');
      }
      if (frame.errorCode == null ||
          frame.sequence != null ||
          frame.recoveryStatus != null ||
          frame.replayedThroughSequence != null) {
        throw StateError('Unauthorized response disclosed protected metadata.');
      }
    } finally {
      await session.cancel();
    }
  });

  return RealtimeSubscriptionConformanceReport(List.unmodifiable(results));
}
