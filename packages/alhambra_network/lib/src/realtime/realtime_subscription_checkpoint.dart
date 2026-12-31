/// A committed position in one server-defined subscription stream.
final class RealtimeSubscriptionCheckpoint {
  const RealtimeSubscriptionCheckpoint({
    required this.sequence,
    this.cursor,
  }) {
    if (sequence < 0) {
      throw ArgumentError.value(sequence, 'sequence');
    }
  }

  /// Monotonically increasing sequence scoped to one subscription.
  final int sequence;

  /// Optional opaque server cursor. It is not interpreted by the client.
  final String? cursor;
}

/// Persistence contract for consumer-committed subscription positions.
///
/// Implementations should make [save] atomic for a subscription key. The
/// coordinator calls save before publishing the new in-memory committed
/// position. A failed save therefore leaves the previous checkpoint active.
abstract interface class RealtimeSubscriptionCheckpointStore {
  Future<RealtimeSubscriptionCheckpoint?> load(String subscriptionId);

  Future<void> save(
    String subscriptionId,
    RealtimeSubscriptionCheckpoint checkpoint,
  );
}

/// Volatile default. Supply a durable implementation when recovery must
/// survive process restarts.
final class InMemoryRealtimeSubscriptionCheckpointStore
    implements RealtimeSubscriptionCheckpointStore {
  final Map<String, RealtimeSubscriptionCheckpoint> _values = {};

  @override
  Future<RealtimeSubscriptionCheckpoint?> load(String subscriptionId) async =>
      _values[subscriptionId];

  @override
  Future<void> save(
    String subscriptionId,
    RealtimeSubscriptionCheckpoint checkpoint,
  ) async {
    final current = _values[subscriptionId];
    if (current != null && checkpoint.sequence < current.sequence) {
      throw StateError('A subscription checkpoint cannot move backwards.');
    }
    _values[subscriptionId] = checkpoint;
  }
}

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
