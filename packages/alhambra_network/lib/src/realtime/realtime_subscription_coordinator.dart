import 'dart:async';

import 'protocol_message.dart';
import 'realtime_session_client.dart';
import 'realtime_event_checkpoint.dart';
import 'realtime_subscription_events.dart';
import 'realtime_subscription_contract.dart';
import 'realtime_subscription_registry.dart';

/// Backwards-compatible aliases for the canonical protocol identifiers.
abstract final class RealtimeSubscriptionMessageKind {
  static const subscribe = RealtimeSubscriptionProtocol.subscribe;
  static const unsubscribe = RealtimeSubscriptionProtocol.unsubscribe;
  static const acknowledgement = RealtimeSubscriptionProtocol.acknowledgement;
  static const event = RealtimeSubscriptionProtocol.event;
}

/// Server acknowledgement for a subscription operation.
final class RealtimeSubscriptionAcknowledgement {
  const RealtimeSubscriptionAcknowledgement({
    required this.requestId,
    required this.subscriptionId,
    required this.operation,
    required this.accepted,
    this.errorCode,
    this.recovery,
  });

  final String requestId;
  final String subscriptionId;
  final String operation;
  final bool accepted;
  final String? errorCode;
  final RealtimeSubscriptionRecoveryMetadata? recovery;
}

/// An ordered server event. Call [commit] only after application processing succeeds.
final class RealtimeSubscriptionEvent {
  const RealtimeSubscriptionEvent({
    required this.subscription,
    required this.message,
    required this.sequence,
    required this.decision,
    this.cursor,
  });

  final RealtimeSubscription subscription;
  final RealtimeMessage message;
  final int sequence;
  final String? cursor;
  final RealtimeEventDecision decision;

  Future<void> commit() => decision.commit();
}

/// Coordinates desired intent, acknowledgements and consumer-committed cursors.
///
/// Sequence numbers are scoped to a subscription. The coordinator never
/// advances a checkpoint on receipt; consumers must explicitly commit.
final class RealtimeSubscriptionCoordinator {
  RealtimeSubscriptionCoordinator({
    RealtimeSubscriptionRegistry? registry,
    RealtimeEventCheckpointTracker? checkpointTracker,
    this.supportsServerResume = false,
    this.acknowledgementTimeout = const Duration(seconds: 10),
    DateTime Function()? clock,
  })  : registry = registry ?? RealtimeSubscriptionRegistry(),
        checkpointTracker = checkpointTracker ??
            RealtimeEventCheckpointTracker(
              store: InMemoryRealtimeSubscriptionCheckpointStore(),
            ),
        _ownsCheckpointTracker = checkpointTracker == null,
        _clock = clock ?? DateTime.now {
    if (acknowledgementTimeout <= Duration.zero) {
      throw ArgumentError.value(
        acknowledgementTimeout,
        'acknowledgementTimeout',
      );
    }
  }

  final RealtimeSubscriptionRegistry registry;
  /// Canonical RT-08 ordering and checkpoint owner for this coordinator.
  final RealtimeEventCheckpointTracker checkpointTracker;
  final bool _ownsCheckpointTracker;

  /// Enable only when the server implements the documented resume contract.
  final bool supportsServerResume;
  final Duration acknowledgementTimeout;
  final DateTime Function() _clock;
  final StreamController<RealtimeSubscriptionAcknowledgement>
      _acknowledgements =
      StreamController<RealtimeSubscriptionAcknowledgement>.broadcast();
  final StreamController<RealtimeSubscriptionEvent> _events =
      StreamController<RealtimeSubscriptionEvent>.broadcast();
  final StreamController<RealtimeSubscriptionReplayComplete>
      _replayCompletions =
      StreamController<RealtimeSubscriptionReplayComplete>.broadcast();
  final StreamController<RealtimeSubscriptionRecoveryRequired>
      _recoveryRequirements =
      StreamController<RealtimeSubscriptionRecoveryRequired>.broadcast();
  final StreamController<RealtimeSubscriptionGap> _gaps =
      StreamController<RealtimeSubscriptionGap>.broadcast();
  final StreamController<RealtimeSubscriptionOrderingIssue> _orderingIssues =
      StreamController<RealtimeSubscriptionOrderingIssue>.broadcast();

  RealtimeSessionClient? _session;
  StreamSubscription<RealtimeSessionEvent>? _sessionEvents;
  final Map<String, _PendingSubscriptionOperation> _pending = {};
  final Set<String> _confirmedSubscriptionIds = {};
  Future<void> _operationTail = Future<void>.value();
  int _nextRequestId = 0;
  int _sessionGeneration = 0;
  bool _disposed = false;

  Stream<RealtimeSubscriptionAcknowledgement> get acknowledgements =>
      _acknowledgements.stream;
  Stream<RealtimeSubscriptionEvent> get events => _events.stream;
  Stream<RealtimeSubscriptionReplayComplete> get replayCompletions =>
      _replayCompletions.stream;
  Stream<RealtimeSubscriptionRecoveryRequired> get recoveryRequirements =>
      _recoveryRequirements.stream;
  Stream<RealtimeSubscriptionGap> get gaps => _gaps.stream;
  Stream<RealtimeSubscriptionOrderingIssue> get orderingIssues =>
      _orderingIssues.stream;
  bool get isAttached => _session?.state == RealtimeSessionState.ready;

  Future<RealtimeSubscriptionCheckpoint?> checkpointFor(
    String subscriptionId,
  ) =>
      checkpointTracker.checkpointFor(subscriptionId);

  /// Binds a ready session, loads checkpoints and restores desired subscriptions.
  Future<void> attach(RealtimeSessionClient session) async {
    _ensureActive();
    if (session.state != RealtimeSessionState.ready) {
      throw StateError(
        'Cannot attach subscriptions to a session that is not ready.',
      );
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
        await _sendOperation(
          operation: 'subscribe',
          subscription: subscription,
        );
        _ensureGeneration(generation);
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
      await _sendOperation(
        operation: 'subscribe',
        subscription: subscription,
      );
      _ensureGeneration(generation);
      _confirmedSubscriptionIds.add(subscription.id);
    });
  }

  /// Removes intent only after the server acknowledges unsubscription.
  Future<bool> unsubscribe(String subscriptionId) async {
    _ensureActive();
    final subscription = registry[subscriptionId];
    if (subscription == null) return false;
    if (isAttached) {
      final generation = _sessionGeneration;
      await _serialize(() async {
        _ensureGeneration(generation);
        await _sendOperation(
          operation: 'unsubscribe',
          subscription: subscription,
        );
        _confirmedSubscriptionIds.remove(subscription.id);
      });
    }
    registry.remove(subscriptionId);
    return true;
  }

  /// Detaches without deleting desired intent or committed checkpoints.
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
    if (_ownsCheckpointTracker) checkpointTracker.dispose();
    await _acknowledgements.close();
    await _events.close();
    await _replayCompletions.close();
    await _recoveryRequirements.close();
    await _gaps.close();
    await _orderingIssues.close();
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
    final checkpoint = operation == 'subscribe' && supportsServerResume
        ? await checkpointTracker.checkpointFor(subscription.id)
        : null;
    if (!identical(_session, session) ||
        session.state != RealtimeSessionState.ready) {
      throw StateError('Realtime session changed before subscription send.');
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
        schemaId: RealtimeSubscriptionProtocol.schemaId,
        schemaVersion: RealtimeSubscriptionProtocol.schemaVersion,
        payload: {
          'request_id': requestId,
          'subscription_id': subscription.id,
          'selector': subscription.selector,
          'operation': operation,
          if (operation == 'subscribe' &&
              supportsServerResume &&
              checkpoint != null)
            'resume': RealtimeSubscriptionResumePosition(
              afterSequence: checkpoint.sequence,
              cursor: checkpoint.cursor,
            ).toJson(),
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
        unawaited(_handleSubscriptionEvent(message, generation));
      } else if (message.kind == RealtimeSubscriptionProtocol.replayComplete) {
        _handleReplayComplete(message);
      } else if (message.kind ==
          RealtimeSubscriptionProtocol.recoveryRequired) {
        _handleRecoveryRequired(message);
      }
    } else if (event is RealtimeSessionFailure ||
        event is RealtimeSessionClosed) {
      _session = null;
      _sessionGeneration++;
      unawaited(_sessionEvents?.cancel());
      _sessionEvents = null;
      _confirmedSubscriptionIds.clear();
      _failPending(
        StateError('Realtime session ended during subscription operation.'),
      );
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
    final rawRecovery = payload['recovery'];
    if (requestId is! String ||
        subscriptionId is! String ||
        operation is! String ||
        accepted is! bool ||
        (errorCode != null && errorCode is! String) ||
        (rawRecovery != null && rawRecovery is! Map)) {
      return;
    }
    final pending = _pending[requestId];
    if (pending == null ||
        pending.completer.isCompleted ||
        pending.subscriptionId != subscriptionId ||
        pending.operation != operation) return;
    RealtimeSubscriptionRecoveryMetadata? recovery;
    if (rawRecovery is Map) {
      try {
        recovery = RealtimeSubscriptionRecoveryMetadata.fromJson(
          Map<String, Object?>.from(rawRecovery),
        );
      } on FormatException catch (error) {
        pending.completer.completeError(error);
        return;
      } on ArgumentError catch (error) {
        pending.completer.completeError(error);
        return;
      }
    }
    final acknowledgement = RealtimeSubscriptionAcknowledgement(
      requestId: requestId,
      subscriptionId: subscriptionId,
      operation: operation,
      accepted: accepted,
      errorCode: errorCode as String?,
      recovery: recovery,
    );
    _acknowledgements.add(acknowledgement);
    pending.completer.complete(acknowledgement);
  }


  void _handleReplayComplete(RealtimeMessage message) {
    final payload = message.payload;
    if (payload == null) return;
    try {
      _replayCompletions.add(
        RealtimeSubscriptionReplayComplete.fromJson(payload),
      );
    } on Object catch (error) {
      _orderingIssues.add(RealtimeSubscriptionOrderingIssue(
        subscriptionId: payload['subscription_id'] is String
            ? payload['subscription_id']! as String
            : '',
        messageId: message.messageId,
        reason: error.toString(),
      ));
    }
  }

  void _handleRecoveryRequired(RealtimeMessage message) {
    final payload = message.payload;
    if (payload == null) return;
    try {
      _recoveryRequirements.add(
        RealtimeSubscriptionRecoveryRequired.fromJson(payload),
      );
    } on Object catch (error) {
      _orderingIssues.add(RealtimeSubscriptionOrderingIssue(
        subscriptionId: payload['subscription_id'] is String
            ? payload['subscription_id']! as String
            : '',
        messageId: message.messageId,
        reason: error.toString(),
      ));
    }
  }

  Future<void> _handleSubscriptionEvent(
    RealtimeMessage message,
    int generation,
  ) async {
    final payload = message.payload;
    final subscriptionId = payload?['subscription_id'];
    if (subscriptionId is! String ||
        !_confirmedSubscriptionIds.contains(subscriptionId)) return;
    final subscription = registry[subscriptionId];
    if (subscription == null) return;
    try {
      final decision = await checkpointTracker.classify(
        subscriptionId: subscriptionId,
        message: message,
      );
      if (generation != _sessionGeneration ||
          !_confirmedSubscriptionIds.contains(subscriptionId)) return;
      if (decision.disposition == RealtimeEventDisposition.duplicate) return;
      if (decision.disposition == RealtimeEventDisposition.gap) {
        _gaps.add(RealtimeSubscriptionGap(
          subscriptionId: subscriptionId,
          expectedSequence: decision.expectedSequence ?? decision.sequence,
          receivedSequence: decision.sequence,
          decision: decision,
        ));
        return;
      }
      _events.add(RealtimeSubscriptionEvent(
        subscription: subscription,
        message: message,
        sequence: decision.sequence,
        cursor: decision.cursor,
        decision: decision,
      ));
    } on Object catch (error) {
      if (generation != _sessionGeneration) return;
      _orderingIssues.add(RealtimeSubscriptionOrderingIssue(
        subscriptionId: subscriptionId,
        messageId: message.messageId,
        reason: error.toString(),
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
