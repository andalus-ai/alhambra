import 'realtime_event_checkpoint.dart';

/// A detected discontinuity in a subscription's per-subscription sequence.
///
/// After the consumer reconciles the missing range through server backfill or
/// an authoritative snapshot, it may explicitly advance with
/// [commitAfterGapRecovery].
final class RealtimeSubscriptionGap {
  const RealtimeSubscriptionGap({
    required this.subscriptionId,
    required this.expectedSequence,
    required this.receivedSequence,
    required this.decision,
  });

  final String subscriptionId;
  final int expectedSequence;
  final int receivedSequence;
  final RealtimeEventDecision decision;

  Future<void> commitAfterGapRecovery() =>
      decision.commitAfterGapRecovery();
}

/// A malformed or unusable ordered-event envelope.
final class RealtimeSubscriptionOrderingIssue {
  const RealtimeSubscriptionOrderingIssue({
    required this.subscriptionId,
    required this.messageId,
    required this.reason,
  });

  final String subscriptionId;
  final String messageId;
  final String reason;
}
