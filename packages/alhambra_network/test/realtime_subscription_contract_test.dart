import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

void main() {
  group('Realtime subscription server contract', () {
    test('resume position round-trips without interpreting its cursor', () {
      final position = RealtimeSubscriptionResumePosition(
        afterSequence: 42,
        cursor: 'opaque/server/token',
      );

      expect(
        RealtimeSubscriptionResumePosition.fromJson(position.toJson())
            .afterSequence,
        42,
      );
      expect(
        RealtimeSubscriptionResumePosition.fromJson(position.toJson()).cursor,
        'opaque/server/token',
      );
    });

    test('rejects malformed resume positions', () {
      expect(
        () => RealtimeSubscriptionResumePosition.fromJson(
          const {'after_sequence': '42'},
        ),
        throwsFormatException,
      );
      expect(
        () => RealtimeSubscriptionResumePosition.fromJson(
          const {'after_sequence': 42, 'cursor': ''},
        ),
        throwsFormatException,
      );
    });

    test('recovery metadata round-trips the fixed replay high-water mark', () {
      final metadata = RealtimeSubscriptionRecoveryMetadata(
        status: RealtimeSubscriptionRecoveryStatus.replaying,
        requestedAfterSequence: 12,
        earliestAvailableSequence: 4,
        replayThroughSequence: 20,
        streamHeadSequence: 23,
      );

      final decoded =
          RealtimeSubscriptionRecoveryMetadata.fromJson(metadata.toJson());
      expect(decoded.status, RealtimeSubscriptionRecoveryStatus.replaying);
      expect(decoded.requestedAfterSequence, 12);
      expect(decoded.replayThroughSequence, 20);
      expect(decoded.streamHeadSequence, 23);
    });

    test('rejects replay high-water mark beyond observed stream head', () {
      expect(
        () => RealtimeSubscriptionRecoveryMetadata(
          status: RealtimeSubscriptionRecoveryStatus.replaying,
          replayThroughSequence: 24,
          streamHeadSequence: 23,
        ),
        throwsArgumentError,
      );
      expect(
        () => RealtimeSubscriptionRecoveryMetadata(
          status: RealtimeSubscriptionRecoveryStatus.replaying,
        ),
        throwsArgumentError,
      );
    });

    test('parses explicit expired and unsupported recovery outcomes', () {
      expect(
        RealtimeSubscriptionRecoveryMetadata.fromJson(const {
          'status': 'cursor_expired',
          'requested_after_sequence': 3,
          'earliest_available_sequence': 10,
          'stream_head_sequence': 18,
          'error_code': 'subscription.cursor_expired',
        }).status,
        RealtimeSubscriptionRecoveryStatus.cursorExpired,
      );
      expect(
        RealtimeSubscriptionRecoveryStatus.parse('unsupported'),
        RealtimeSubscriptionRecoveryStatus.unsupported,
      );
    });

    test('replay completion is an explicit barrier', () {
      final barrier = RealtimeSubscriptionReplayComplete(
        subscriptionId: 'orders',
        replayedThroughSequence: 20,
        streamHeadSequence: 20,
      );
      final decoded =
          RealtimeSubscriptionReplayComplete.fromJson(barrier.toJson());

      expect(decoded.subscriptionId, 'orders');
      expect(decoded.replayedThroughSequence, 20);
      expect(decoded.streamHeadSequence, 20);
      expect(
        () => RealtimeSubscriptionReplayComplete(
          subscriptionId: 'orders',
          replayedThroughSequence: 21,
          streamHeadSequence: 20,
        ),
        throwsArgumentError,
      );
      expect(
        () => RealtimeSubscriptionReplayComplete(
          subscriptionId: 'orders',
          replayedThroughSequence: 19,
          streamHeadSequence: 20,
        ),
        throwsArgumentError,
      );
    });

    test('recovery-required payload carries explicit retention failure', () {
      final recovery = RealtimeSubscriptionRecoveryRequired(
        subscriptionId: 'orders',
        recovery: RealtimeSubscriptionRecoveryMetadata(
          status: RealtimeSubscriptionRecoveryStatus.cursorExpired,
          requestedAfterSequence: 3,
          earliestAvailableSequence: 10,
          streamHeadSequence: 18,
          errorCode: 'subscription.cursor_expired',
        ),
      );
      final decoded =
          RealtimeSubscriptionRecoveryRequired.fromJson(recovery.toJson());

      expect(decoded.subscriptionId, 'orders');
      expect(
        decoded.recovery.status,
        RealtimeSubscriptionRecoveryStatus.cursorExpired,
      );
      expect(
        () => RealtimeSubscriptionRecoveryRequired(
          subscriptionId: 'orders',
          recovery: RealtimeSubscriptionRecoveryMetadata(
            status: RealtimeSubscriptionRecoveryStatus.replaying,
          ),
        ),
        throwsArgumentError,
      );
    });

    test('message kinds and schema are stable protocol identifiers', () {
      expect(RealtimeSubscriptionProtocol.schemaVersion, 1);
      expect(
        RealtimeSubscriptionProtocol.replayComplete,
        'realtime.subscription.replay_complete',
      );
      expect(
        RealtimeSubscriptionProtocol.recoveryRequired,
        'realtime.subscription.recovery_required',
      );
    });
  });
}
