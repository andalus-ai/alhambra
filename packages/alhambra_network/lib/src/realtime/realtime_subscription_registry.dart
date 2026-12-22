/// Opaque client-side handle for a server-authorized subscription.
final class RealtimeSubscription {
  const RealtimeSubscription({
    required this.id,
    required this.selector,
  });

  final String id;

  /// Capability-owned selector. This value is not authorization proof.
  final String selector;

  @override
  bool operator ==(Object other) =>
      other is RealtimeSubscription &&
      other.id == id &&
      other.selector == selector;

  @override
  int get hashCode => Object.hash(id, selector);
}

/// Tracks local subscription intent independently from any transport.
///
/// The host remains responsible for server authorization and for restoring
/// subscriptions only after reconnect and fresh authorization.
final class RealtimeSubscriptionRegistry {
  final Map<String, RealtimeSubscription> _subscriptions = {};
  bool _disposed = false;

  Iterable<RealtimeSubscription> get active =>
      List.unmodifiable(_subscriptions.values);

  int get length => _subscriptions.length;

  void add(RealtimeSubscription subscription) {
    _ensureActive();
    if (subscription.id.trim().isEmpty ||
        subscription.selector.trim().isEmpty) {
      throw ArgumentError('Subscription id and selector must not be empty.');
    }
    final existing = _subscriptions[subscription.id];
    if (existing != null && existing != subscription) {
      throw StateError('A different subscription already uses this id.');
    }
    _subscriptions[subscription.id] = subscription;
  }

  bool remove(String subscriptionId) {
    _ensureActive();
    return _subscriptions.remove(subscriptionId) != null;
  }

  RealtimeSubscription? operator [](String subscriptionId) =>
      _subscriptions[subscriptionId];

  void clear() {
    _ensureActive();
    _subscriptions.clear();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _subscriptions.clear();
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('RealtimeSubscriptionRegistry has been disposed.');
    }
  }
}
