/// A detected discontinuity in a subscription's per-subscription sequence.
final class RealtimeSubscriptionGap {
  const RealtimeSubscriptionGap({
    required this.subscriptionId,
    required this.expectedSequence,
    required this.receivedSequence,
  });

  final String subscriptionId;
  final int expectedSequence;
  final int receivedSequence;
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
