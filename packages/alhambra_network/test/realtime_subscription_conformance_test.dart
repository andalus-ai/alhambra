import 'dart:async';

import 'package:alhambra_network/alhambra_network_testing.dart';
import 'package:test/test.dart';

final class _FakeSession implements RealtimeSubscriptionConformanceSession {
  _FakeSession({
    required Stream<RealtimeSubscriptionConformanceFrame> frames,
    required Completer<void> replayStarted,
  })  : _frames = frames,
        _replayStarted = replayStarted;

  final Stream<RealtimeSubscriptionConformanceFrame> _frames;
  final Completer<void> _replayStarted;
  final Completer<void> _release = Completer<void>();

  @override
  Future<void> get replayStarted => _replayStarted.future;

  @override
  Stream<RealtimeSubscriptionConformanceFrame> get frames => _frames;

  @override
  Future<void> releaseReplay() async {
    if (!_release.isCompleted) _release.complete();
  }

  Future<void> get released => _release.future;

  @override
  Future<void> cancel() async {}
}

final class _FakeAdapter implements RealtimeSubscriptionConformanceAdapter {
  final Map<String, int> _heads = {};
  final Map<String, int> _retentionFloors = {};
  final Map<String, List<int>> _events = {};
  bool _resumeSupported = true;

  String _key(RealtimeSubscriptionConformanceScope scope) =>
      '${scope.tenantId}:${scope.subscriptionId}';

  @override
  Future<void> reset() async {
    _heads.clear();
    _retentionFloors.clear();
    _events.clear();
    _resumeSupported = true;
  }

  @override
  Future<void> createStream(RealtimeSubscriptionConformanceScope scope) async {
    _heads[_key(scope)] = 0;
    _retentionFloors[_key(scope)] = 1;
    _events[_key(scope)] = [];
  }

  @override
  Future<RealtimeSubscriptionConformanceEvent> append({
    required RealtimeSubscriptionConformanceScope scope,
    required String payload,
  }) async {
    final key = _key(scope);
    final sequence = (_heads[key] ?? 0) + 1;
    _heads[key] = sequence;
    _events[key]!.add(sequence);
    return RealtimeSubscriptionConformanceEvent(
      sequence: sequence,
      cursor: 'cursor-$sequence',
    );
  }

  @override
  Future<void> appendAndRollback({
    required RealtimeSubscriptionConformanceScope scope,
    required String payload,
  }) async {}

  @override
  Future<void> setRetentionFloor({
    required RealtimeSubscriptionConformanceScope scope,
    required int earliestAvailableSequence,
  }) async {
    _retentionFloors[_key(scope)] = earliestAvailableSequence;
  }

  @override
  Future<void> setResumeSupported({required bool supported}) async {
    _resumeSupported = supported;
  }

  @override
  Future<RealtimeSubscriptionConformanceSession> subscribe(
    RealtimeSubscriptionConformanceRequest request, {
    bool pauseReplay = false,
  }) async {
    final ownerKey = 'tenant-a:orders-a';
    final controller =
        StreamController<RealtimeSubscriptionConformanceFrame>(sync: true);
    final started = Completer<void>();
    final session = _FakeSession(
      frames: controller.stream,
      replayStarted: started,
    );

    Future<void> emit() async {
      if (request.authenticatedTenantId != 'tenant-a' ||
          request.authenticatedPrincipalId != 'principal-a') {
        controller.add(const RealtimeSubscriptionConformanceFrame(
          type: RealtimeSubscriptionConformanceFrameType.rejected,
          errorCode: 'authorization.denied',
        ));
        await controller.close();
        return;
      }
      if (!_resumeSupported && request.afterSequence != null) {
        controller.add(const RealtimeSubscriptionConformanceFrame(
          type: RealtimeSubscriptionConformanceFrameType.recoveryRequired,
          recoveryStatus: 'unsupported',
        ));
        await controller.close();
        return;
      }
      if (request.cursor != null &&
          request.cursor != 'cursor-${request.afterSequence}') {
        controller.add(const RealtimeSubscriptionConformanceFrame(
          type: RealtimeSubscriptionConformanceFrameType.recoveryRequired,
          recoveryStatus: 'cursor_invalid',
        ));
        await controller.close();
        return;
      }
      final after = request.afterSequence ?? 0;
      if (after < (_retentionFloors[ownerKey] ?? 1) - 1) {
        controller.add(const RealtimeSubscriptionConformanceFrame(
          type: RealtimeSubscriptionConformanceFrameType.recoveryRequired,
          recoveryStatus: 'cursor_expired',
        ));
        await controller.close();
        return;
      }
      final head = _heads[ownerKey] ?? 0;
      started.complete();
      if (pauseReplay) await session.released;
      for (final sequence in _events[ownerKey]!) {
        if (sequence > after && sequence <= head) {
          controller.add(RealtimeSubscriptionConformanceFrame(
            type: RealtimeSubscriptionConformanceFrameType.event,
            sequence: sequence,
          ));
        }
      }
      controller.add(RealtimeSubscriptionConformanceFrame(
        type: RealtimeSubscriptionConformanceFrameType.replayComplete,
        replayedThroughSequence: head,
        streamHeadSequence: head,
      ));
      // In the fake, the concurrent append is the final sequence after H.
      for (final sequence in _events[ownerKey]!) {
        if (sequence > head) {
          controller.add(RealtimeSubscriptionConformanceFrame(
            type: RealtimeSubscriptionConformanceFrameType.event,
            sequence: sequence,
          ));
        }
      }
      await controller.close();
    }

    unawaited(emit());
    return session;
  }
}

void main() {
  test('shared backend conformance harness reports its fixture outcomes',
      () async {
    final report = await runRealtimeSubscriptionConformance(_FakeAdapter());

    expect(report.cases, hasLength(8));
    expect(report.failedCount, 0, reason: report.cases
        .where((result) => !result.passed)
        .map((result) => '${result.name}: ${result.failure}')
        .join('\n'));
  });
}
