import 'dart:async';

import 'protocol_message.dart';
import 'realtime_session_client.dart';
import 'realtime_event_checkpoint.dart';
import 'realtime_subscription_events.dart';
import 'realtime_subscription_contract.dart';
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
    this.recovery,
  });

  final String requestId;
  final String subscriptionId;
  final String operation;
  final bool accepted;
  final String? errorCode;
  final RealtimeSubscriptionRecoveryMetadata? recovery;
}

/// An ordered server event. Call [RealtimeSubscriptionCoordinator.commitEvent]
/// only after the application has successfully processed the event.
final class RealtimeSubscriptionEvent {
  const RealtimeSubscriptionEvent({
    required this.subscription,
    required this.message,
    required this.sequence,
    this.cursor,
  });

  final RealtimeSubscription subscription;
  final RealtimeMessage message;
  final int sequence;
  final String? cursor;
}

/// Coordinates desired intent, acknowledgements and consumer-committed cursors.
///
/// Sequence numbers are scoped to a subscription. The coordinator never
/// advances a checkpoint on receipt; consumers must explicitly commit.
final class RealtimeSubscriptionCoordinator {
  RealtimeSubscriptionCoordinator({
    RealtimeSubscriptionRegistry? registry,
    RealtimeSubscriptionCheckpointStore? checkpointStore,
    this.supportsServerResume = false,
    this.acknowledgementTimeout = const Duration(seconds: 10),
    DateTime Function()? clock,
  })  : registry = registry ?? RealtimeSubscriptionRegistry(),
        checkpointStore =
            checkpointStore ?? InMemoryRealtimeSubscriptionCheckpointStore(),
        _clock = clock ?? DateTime.now {
    if (acknowledgementTimeout <= Duration.zero) {
      throw ArgumentError.value(
        acknowledgementTimeout,
        'acknowledgementTimeout',
      );
    }
  }

  final RealtimeSubscriptionRegistry registry;
  final RealtimeSubscriptionCheckpointStore checkpointStore;

  /// Enable only when the server implements the documented resume contract.
  final bool supportsServerResume;
  final Duration acknowledgementTimeout;
  final DateTime Function() _clock;
  final StreamController<RealtimeSubscriptionAcknowledgement>
      _acknowledgements =
      StreamController<RealtimeSubscriptionAcknowledgement>.broadcast();
  final StreamController<RealtimeSubscriptionEvent> _events =
      StreamController<RealtimeSubscriptionEvent>.broadcast();
  final StreamController<RealtimeSubscriptionGap> _gaps =
      StreamController<RealtimeSubscriptionGap>.broadcast();
  final StreamController<RealtimeSubscriptionOrderingIssue> _orderingIssues =
      StreamController<RealtimeSubscriptionOrderingIssue>.broadcast();

  RealtimeSessionClient? _session;
  StreamSubscription<RealtimeSessionEvent>? _sessionEvents;
  final Map<String, _PendingSubscriptionOperation> _pending = {};
  final Set<String> _confirmedSubscriptionIds = {};
  final Map<String, RealtimeSubscriptionCheckpoint> _checkpoints = {};
  final Map<String, RealtimeSubscriptionEvent> _uncommittedEvents = {};
  Future<void> _operationTail = Future<void>.value();
  int _nextRequestId = 0;
  int _sessionGeneration = 0;
  bool _disposed = false;

  Stream<RealtimeSubscriptionAcknowledgement> get acknowledgements =>
      _acknowledgements.stream;
  Stream<RealtimeSubscriptionEvent> get events => _events.stream;
  Stream<RealtimeSubscriptionGap> get gaps => _gaps.stream;
  Stream<RealtimeSubscriptionOrderingIssue> get orderingIssues =>
      _orderingIssues.stream;
  bool get isAttached => _session?.state == RealtimeSessionState.ready;

  RealtimeSubscriptionCheckpoint? checkpointFor(String subscriptionId) =>
      _checkpoints[subscriptionId];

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
        final checkpoint = await checkpointStore.load(subscription.id);
        _ensureGeneration(generation);
        if (checkpoint != null) {
          _checkpoints[subscription.id] = checkpoint;
        } else {
          _checkpoints.remove(subscription.id);
        }
        await _sendOperation(
          operation: 'subscribe',
          subscription: subscription,
          checkpoint: checkpoint,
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
      final checkpoint = await checkpointStore.load(subscription.id);
      _ensureGeneration(generation);
      if (checkpoint != null) _checkpoints[subscription.id] = checkpoint;
      await _sendOperation(
        operation: 'subscribe',
        subscription: subscription,
        checkpoint: checkpoint,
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
    _uncommittedEvents.remove(subscriptionId);
    return true;
  }

  /// Persistently commits exactly the next event after successful processing.
  ///
  /// The store write completes before the in-memory cursor advances. Events
  /// must be committed in sequence; an event received after an uncommitted
  /// predecessor is reported as a gap and is not forwarded.
  Future<void> commitEvent(RealtimeSubscriptionEvent event) async {
    _ensureActive();
    final subscriptionId = event.subscription.id;
    final pending = _uncommittedEvents[subscriptionId];
    if (!identical(pending, event)) {
      throw StateError('Event is stale, already committed, or not pending.');
    }
    final current = _checkpoints[subscriptionId];
    final expected = (current?.sequence ?? 0) + 1;
    if (event.sequence != expected) {
      throw StateError('Expected sequence $expected, got ${event.sequence}.');
    }
    final next = RealtimeSubscriptionCheckpoint(
      subscriptionId: subscriptionId,
      sequence: event.sequence,
      cursor: event.cursor,
    );
    await checkpointStore.save(next);
    _checkpoints[subscriptionId] = next;
    _uncommittedEvents.remove(subscriptionId);
  }

  /// Detaches without deleting desired intent or committed checkpoints.
  Future<void> detach() async {
    await _sessionEvents?.cancel();
    _sessionEvents = null;
    _session = null;
    _sessionGeneration++;
    _confirmedSubscriptionIds.clear();
    _uncommittedEvents.clear();
    _failPending(StateError('Realtime subscription session detached.'));
  }

  Future<void> dispose() async {
    if (_disposed) return;
    await detach();
    _disposed = true;
    registry.dispose();
    await _acknowledgements.close();
    await _events.close();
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
    RealtimeSubscriptionCheckpoint? checkpoint,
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
        _handleSubscriptionEvent(message);
      }
    } else if (event is RealtimeSessionFailure ||
        event is RealtimeSessionClosed) {
      _session = null;
      _sessionGeneration++;
      unawaited(_sessionEvents?.cancel());
      _sessionEvents = null;
      _confirmedSubscriptionIds.clear();
      _uncommittedEvents.clear();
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

  void _handleSubscriptionEvent(RealtimeMessage message) {
    final payload = message.payload;
    final subscriptionId = payload?['subscription_id'];
    if (subscriptionId is! String ||
        !_confirmedSubscriptionIds.contains(subscriptionId)) return;
    final subscription = registry[subscriptionId];
    if (subscription == null) return;
    final sequence = message.sequence ?? payload?['sequence'];
    final cursor = payload?['cursor'];
    if (sequence is! int ||
        sequence < 1 ||
        (cursor != null && cursor is! String)) {
      _orderingIssues.add(RealtimeSubscriptionOrderingIssue(
        subscriptionId: subscriptionId,
        messageId: message.messageId,
        reason: 'A positive integer sequence and optional string cursor are required.',
      ));
      return;
    }
    final committed = _checkpoints[subscriptionId]?.sequence ?? 0;
    if (sequence <= committed) return; // Duplicate or stale delivery.
    final expected = committed + 1;
    final pendingEvent = _uncommittedEvents[subscriptionId];
    if (pendingEvent?.sequence == sequence) return;
    if (sequence != expected || pendingEvent != null) {
      _gaps.add(RealtimeSubscriptionGap(
        subscriptionId: subscriptionId,
        expectedSequence: expected,
        receivedSequence: sequence,
      ));
      return;
    }
    final event = RealtimeSubscriptionEvent(
      subscription: subscription,
      message: message,
      sequence: sequence,
      cursor: cursor as String?,
    );
    _uncommittedEvents[subscriptionId] = event;
    _events.add(event);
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
