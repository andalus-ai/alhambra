import 'dart:async';

import 'protocol_message.dart';
import 'realtime_session_client.dart';
import 'realtime_subscription_registry.dart';

abstract final class RealtimeSubscriptionMessageKind {
  static const subscribe = 'realtime.subscription.subscribe';
  static const unsubscribe = 'realtime.subscription.unsubscribe';
  static const acknowledgement = 'realtime.subscription.ack';
  static const event = 'realtime.subscription.event';
}

/// Server acknowledgement for a subscription operation.
final class RealtimeSubscriptionAcknowledgement {
  const RealtimeSubscriptionAcknowledgement({
    required this.requestId,
    required this.subscriptionId,
    required this.operation,
    required this.accepted,
    this.errorCode,
  });

  final String requestId;
  final String subscriptionId;
  final String operation;
  final bool accepted;
  final String? errorCode;
}

/// A server-published event associated with an active local subscription.
final class RealtimeSubscriptionEvent {
  const RealtimeSubscriptionEvent({
    required this.subscription,
    required this.message,
  });

  final RealtimeSubscription subscription;
  final RealtimeMessage message;
}

/// Coordinates local subscription intent with one ready protocol session.
///
/// Call [attach] after each successful session handshake. It re-establishes
/// every desired subscription and waits for explicit server acknowledgements.
/// It does not persist cursors, replay missed events, or authorize selectors.
final class RealtimeSubscriptionCoordinator {
  RealtimeSubscriptionCoordinator({
    RealtimeSubscriptionRegistry? registry,
    this.acknowledgementTimeout = const Duration(seconds: 10),
    DateTime Function()? clock,
  })  : registry = registry ?? RealtimeSubscriptionRegistry(),
        _clock = clock ?? DateTime.now {
    if (acknowledgementTimeout <= Duration.zero) {
      throw ArgumentError.value(
        acknowledgementTimeout,
        'acknowledgementTimeout',
      );
    }
  }

  final RealtimeSubscriptionRegistry registry;
  final Duration acknowledgementTimeout;
  final DateTime Function() _clock;
  final StreamController<RealtimeSubscriptionEvent> _events =
      StreamController<RealtimeSubscriptionEvent>.broadcast();

  RealtimeSessionClient? _session;
  StreamSubscription<RealtimeSessionEvent>? _sessionEvents;
  final Map<String, _PendingSubscriptionOperation> _pending = {};
  final Set<String> _confirmedSubscriptionIds = {};
  Future<void> _operationTail = Future<void>.value();
  int _nextRequestId = 0;
  int _sessionGeneration = 0;
  bool _disposed = false;

  Stream<RealtimeSubscriptionEvent> get events => _events.stream;
  bool get isAttached => _session?.state == RealtimeSessionState.ready;

  /// Binds a ready session and restores all desired subscriptions.
  ///
  /// Acknowledgements are required for every restored subscription. If any
  /// restore fails, the returned future fails and the host can inspect the
  /// registry and retry attachment after resolving the server-side issue.
  Future<void> attach(RealtimeSessionClient session) async {
    _ensureActive();
    if (session.state != RealtimeSessionState.ready) {
      throw StateError('Cannot attach subscriptions to a session that is not ready.');
    }
    await detach();
    _session = session;
    final generation = ++_sessionGeneration;
    _sessionEvents = session.events.listen(
      (event) => _onSessionEvent(event, generation),
    );
    for (final subscription in registry.active.toList()) {
      await _serialize(() async {
        _ensureGeneration(generation);
        await _sendOperation(operation: 'subscribe', subscription: subscription);
        _confirmedSubscriptionIds.add(subscription.id);
      });
    }
  }

  /// Records subscription intent, then waits for server acceptance if attached.
  Future<void> subscribe(RealtimeSubscription subscription) async {
    _ensureActive();
    final existing = registry[subscription.id];
    if (existing != null && existing != subscription) {
      throw StateError('A different subscription already uses this id.');
    }
    if (existing == null) registry.add(subscription);
    if (!isAttached || _confirmedSubscriptionIds.contains(subscription.id)) {
      return;
    }
    final generation = _sessionGeneration;
    await _serialize(() async {
      _ensureGeneration(generation);
      if (_confirmedSubscriptionIds.contains(subscription.id)) return;
      await _sendOperation(operation: 'subscribe', subscription: subscription);
      _confirmedSubscriptionIds.add(subscription.id);
    });
  }

  /// Removes intent only after the server acknowledges unsubscription.
  ///
  /// When detached, removing local intent is immediate; a later attach will
  /// therefore not restore it.
  Future<bool> unsubscribe(String subscriptionId) async {
    _ensureActive();
    final subscription = registry[subscriptionId];
    if (subscription == null) return false;
    if (isAttached) {
      final generation = _sessionGeneration;
      await _serialize(() async {
        _ensureGeneration(generation);
        await _sendOperation(operation: 'unsubscribe', subscription: subscription);
        _confirmedSubscriptionIds.remove(subscription.id);
      });
    }
    registry.remove(subscriptionId);
    return true;
  }

  /// Detaches the current session without deleting desired subscription intent.
  Future<void> detach() async {
    await _sessionEvents?.cancel();
    _sessionEvents = null;
    _session = null;
    _sessionGeneration++;
    _confirmedSubscriptionIds.clear();
    _failPending(StateError('Realtime subscription session detached.'));
  }

  Future<void> dispose() async {
    if (_disposed) return;
    await detach();
    _disposed = true;
    registry.dispose();
    await _events.close();
  }

  Future<void> _serialize(Future<void> Function() operation) {
    final result = _operationTail.then((_) => operation());
    _operationTail = result.catchError((Object _) {});
    return result;
  }

  Future<void> _sendOperation({
    required String operation,
    required RealtimeSubscription subscription,
  }) async {
    final session = _session;
    if (session == null || session.state != RealtimeSessionState.ready) {
      throw StateError('No ready realtime session is attached.');
    }
    final requestId =
        'sub-${_clock().microsecondsSinceEpoch}-${++_nextRequestId}';
    final pending = _PendingSubscriptionOperation(
      subscriptionId: subscription.id,
      operation: operation,
    );
    _pending[requestId] = pending;
    try {
      final acknowledgementFuture = pending.completer.future.timeout(
        acknowledgementTimeout,
        onTimeout: () => throw TimeoutException(
          'Realtime subscription $operation acknowledgement timed out.',
        ),
      );
      await session.send(RealtimeMessage(
        messageId: requestId,
        kind: operation == 'subscribe'
            ? RealtimeSubscriptionMessageKind.subscribe
            : RealtimeSubscriptionMessageKind.unsubscribe,
        sentAt: _clock().toUtc(),
        payload: {
          'request_id': requestId,
          'subscription_id': subscription.id,
          'selector': subscription.selector,
          'operation': operation,
        },
      ));
      final acknowledgement = await acknowledgementFuture;
      if (!acknowledgement.accepted) {
        throw RealtimeSubscriptionException(
          acknowledgement.errorCode ?? 'subscription.rejected',
          'Server rejected subscription $operation.',
        );
      }
    } finally {
      _pending.remove(requestId);
    }
  }

  void _onSessionEvent(RealtimeSessionEvent event, int generation) {
    if (generation != _sessionGeneration) return;
    if (event is RealtimeSessionMessage) {
      final message = event.message;
      if (message.kind == RealtimeSubscriptionMessageKind.acknowledgement) {
        _handleAcknowledgement(message);
      } else if (message.kind == RealtimeSubscriptionMessageKind.event) {
        _handleSubscriptionEvent(message);
      }
    } else if (event is RealtimeSessionFailure ||
        event is RealtimeSessionClosed) {
      _session = null;
      _sessionGeneration++;
      unawaited(_sessionEvents?.cancel());
      _sessionEvents = null;
      _confirmedSubscriptionIds.clear();
      _failPending(StateError('Realtime session ended during subscription operation.'));
    }
  }

  void _handleAcknowledgement(RealtimeMessage message) {
    final payload = message.payload;
    if (payload == null) return;
    final requestId = payload['request_id'];
    final subscriptionId = payload['subscription_id'];
    final operation = payload['operation'];
    final accepted = payload['accepted'];
    final errorCode = payload['error_code'];
    if (requestId is! String ||
        subscriptionId is! String ||
        operation is! String ||
        accepted is! bool ||
        (errorCode != null && errorCode is! String)) {
      return;
    }
    final pending = _pending[requestId];
    if (pending == null ||
        pending.completer.isCompleted ||
        pending.subscriptionId != subscriptionId ||
        pending.operation != operation) return;
    pending.completer.complete(RealtimeSubscriptionAcknowledgement(
      requestId: requestId,
      subscriptionId: subscriptionId,
      operation: operation,
      accepted: accepted,
      errorCode: errorCode as String?,
    ));
  }

  void _handleSubscriptionEvent(RealtimeMessage message) {
    final subscriptionId = message.payload?['subscription_id'];
    if (subscriptionId is! String) return;
    final subscription = registry[subscriptionId];
    if (subscription == null ||
        !_confirmedSubscriptionIds.contains(subscriptionId)) return;
    if (!_events.isClosed) {
      _events.add(RealtimeSubscriptionEvent(
        subscription: subscription,
        message: message,
      ));
    }
  }

  void _failPending(Object error) {
    for (final pending in _pending.values) {
      if (!pending.completer.isCompleted) {
        pending.completer.completeError(error);
      }
    }
    _pending.clear();
  }

  void _ensureGeneration(int generation) {
    if (generation != _sessionGeneration || !isAttached) {
      throw StateError('Realtime subscription session changed before operation.');
    }
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('RealtimeSubscriptionCoordinator has been disposed.');
    }
  }
}

final class RealtimeSubscriptionException implements Exception {
  const RealtimeSubscriptionException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'RealtimeSubscriptionException($code): $message';
}


final class _PendingSubscriptionOperation {
  _PendingSubscriptionOperation({
    required this.subscriptionId,
    required this.operation,
  });

  final String subscriptionId;
  final String operation;
  final Completer<RealtimeSubscriptionAcknowledgement> completer =
      Completer<RealtimeSubscriptionAcknowledgement>();
}
