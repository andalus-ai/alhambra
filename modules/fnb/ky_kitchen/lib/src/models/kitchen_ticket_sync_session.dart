import 'dart:async';

import 'kitchen_ticket_sync.dart';
import 'kitchen_ticket_sync_recovery.dart';
import 'kitchen_ticket_sync_replay.dart';
import 'kitchen_ticket_sync_snapshot.dart';

enum KitchenTicketSyncSessionStatus {
  stopped,
  disconnected,
  reconnecting,
  synchronizing,
  live,
  pageLimitReached,
  checkpointConflict,
  failed,
}

class KitchenTicketSyncSessionResult {
  const KitchenTicketSyncSessionResult({
    required this.status,
    required this.cursor,
    required this.eventsApplied,
    required this.recoveryRounds,
  });

  final KitchenTicketSyncSessionStatus status;
  final KitchenTicketSyncCursor cursor;
  final int eventsApplied;
  final int recoveryRounds;
}

/// Owns the handoff between live notifications, durable replay and snapshots.
///
/// Live payloads are wake-up signals; the durable journal is the source of
/// truth. This avoids advancing a checkpoint from an unordered or incomplete
/// transport stream. Apply callbacks must be idempotent. The host must
/// serialize snapshot checkpoint replacement against other recovery workers
/// for the same scope.
class KitchenTicketSyncSession {
  KitchenTicketSyncSession({
    required this.trustedScopeId,
    KitchenTicketSyncPort? syncPort,
    KitchenTicketSyncWakeupPort? wakeupPort,
    required KitchenTicketSyncReplayPort replayPort,
    required KitchenTicketSyncCheckpointPort checkpointPort,
    required KitchenTicketSyncSnapshotPort snapshotPort,
    required Future<void> Function(KitchenTicketSyncSnapshot snapshot) applySnapshot,
    required Future<void> Function(KitchenTicketSyncEvent event) applyEvent,
    this.scopeCoordinator,
    this.maxBufferedNotifications = 4096,
    this.pageSize = 100,
    this.maxPagesPerRound = 20,
    this.maxRecoveryRounds = 8,
  }) : _syncPort = syncPort,
       _wakeupPort = wakeupPort,
       _replayPort = replayPort,
       _checkpointPort = checkpointPort,
       _snapshotPort = snapshotPort,
       _applySnapshot = applySnapshot,
       _applyEvent = applyEvent,
       _recoveryRunner = KitchenTicketSyncRecoveryRunner(
         replayPort: replayPort,
         checkpointPort: checkpointPort,
       ) {
    if (syncPort == null && wakeupPort == null) {
      throw ArgumentError('A Kitchen sync notification or wake-up port is required.');
    }
    if (trustedScopeId.trim().isEmpty || trustedScopeId != trustedScopeId.trim()) {
      throw ArgumentError.value(trustedScopeId, 'trustedScopeId');
    }
    if (maxBufferedNotifications < 1 || pageSize < 1 || pageSize > 500 ||
        maxPagesPerRound < 1 || maxRecoveryRounds < 1) {
      throw ArgumentError('Kitchen sync session limits must be positive and pageSize <= 500.');
    }
  }

  final String trustedScopeId;
  final KitchenTicketSyncPort? _syncPort;
  final KitchenTicketSyncWakeupPort? _wakeupPort;
  final KitchenTicketSyncReplayPort _replayPort;
  final KitchenTicketSyncCheckpointPort _checkpointPort;
  final KitchenTicketSyncSnapshotPort _snapshotPort;
  final Future<void> Function(KitchenTicketSyncSnapshot) _applySnapshot;
  final Future<void> Function(KitchenTicketSyncEvent) _applyEvent;
  /// Optional host-owned cross-instance recovery lock. When omitted, this
  /// instance relies on transactional/idempotent adapter guarantees only.
  final KitchenTicketSyncScopeCoordinator? scopeCoordinator;
  final KitchenTicketSyncRecoveryRunner _recoveryRunner;
  final int maxBufferedNotifications;
  final int pageSize;
  final int maxPagesPerRound;
  final int maxRecoveryRounds;

  StreamSubscription<KitchenTicketSyncEvent>? _subscription;
  StreamSubscription<KitchenTicketSyncWakeup>? _wakeupSubscription;
  Future<KitchenTicketSyncSessionResult>? _running;
  Future<KitchenTicketSyncSessionResult>? _reconnecting;
  Future<void> _lifecycleTail = Future<void>.value();
  bool _started = false;
  bool _transportConnected = false;
  bool _disposed = false;
  bool _bufferOverflowed = false;
  int _bufferedNotifications = 0;
  KitchenTicketSyncSessionStatus _status = KitchenTicketSyncSessionStatus.stopped;
  Object? _error;

  KitchenTicketSyncSessionStatus get status => _status;

  /// Whether the current notification subscription is considered connected.
  /// This remains independently observable when a journal recovery outcome
  /// (for example, a page limit) takes precedence in [status].
  bool get isTransportConnected => _transportConnected;

  Object? get error => _error;

  /// Serialize subscription creation against stop, reconnect and disposal.
  Future<KitchenTicketSyncSessionResult> start({String? stationId}) =>
      _serializeLifecycle(() => _start(stationId: stationId));

  Future<KitchenTicketSyncSessionResult> _start({String? stationId}) async {
    if (_disposed) throw StateError('Kitchen sync session is disposed.');
    if (_started) return synchronize();
    _started = true;
    _transportConnected = true;
    _status = KitchenTicketSyncSessionStatus.synchronizing;
    try {
      if (_wakeupPort != null) {
        _wakeupSubscription = _wakeupPort.watchWakeups(
          trustedScopeId: trustedScopeId,
        ).listen(
          _onWakeup,
          onError: _onTransportError,
          onDone: _onTransportDone,
        );
      } else {
        _subscription = _syncPort!.watchTickets(
          trustedScopeId: trustedScopeId,
        ).listen(
          _onNotification,
          onError: _onTransportError,
          onDone: _onTransportDone,
        );
      }
      return await synchronize();
    } catch (error) {
      _transportConnected = false;
      _error = error;
      _status = KitchenTicketSyncSessionStatus.failed;
      rethrow;
    }
  }

  /// Reconcile the complete trusted scope from its durable checkpoint.
  ///
  /// [stationId] is retained for source compatibility only. A scope-wide
  /// checkpoint must never be advanced from a station-filtered snapshot;
  /// station filtering belongs to the board projection, not this session.
  Future<KitchenTicketSyncSessionResult> synchronize({String? stationId}) {
    if (_disposed) return Future.error(StateError('Kitchen sync session is disposed.'));
    if (!_started) {
      return Future.error(StateError('Kitchen sync session is not started.'));
    }
    final active = _running;
    if (active != null) return active;
    late final Future<KitchenTicketSyncSessionResult> run;
    final coordinated = scopeCoordinator == null
        ? _synchronize()
        : scopeCoordinator!.runExclusive<KitchenTicketSyncSessionResult>(
            trustedScopeId: trustedScopeId,
            action: _synchronize,
          );
    run = coordinated.whenComplete(() {
      _running = null;
      if (_started && !_disposed && _bufferedNotifications > 0) {
        unawaited(synchronize());
      }
    });
    _running = run;
    return run;
  }

  void _onTransportError(Object error, StackTrace stack) {
    if (!_started || _disposed) return;
    _transportConnected = false;
    _error = error;
    // Transport health is separate from durable journal health. Do not claim
    // the session is live after its notification channel has failed.
    _status = KitchenTicketSyncSessionStatus.disconnected;
  }

  void _onTransportDone() {
    if (_started && !_disposed) {
      _transportConnected = false;
      _error = StateError('Kitchen sync notification transport closed.');
      _status = KitchenTicketSyncSessionStatus.disconnected;
    }
  }

  void _onWakeup(KitchenTicketSyncWakeup wakeup) {
    if (!_started || _disposed ||
        wakeup.trustedScopeId != trustedScopeId) return;
    _recordWakeup();
  }

  void _onNotification(KitchenTicketSyncEvent event) {
    if (!_started || _disposed || event.trustedScopeId != trustedScopeId) return;
    _recordWakeup();
  }

  void _recordWakeup() {
    if (!_started || _disposed) return;
    if (_bufferedNotifications < maxBufferedNotifications) {
      _bufferedNotifications++;
    } else {
      _bufferOverflowed = true;
    }
    if (_running == null) unawaited(synchronize());
  }

  Future<KitchenTicketSyncSessionResult> _synchronize() async {
    _status = _transportConnected
        ? KitchenTicketSyncSessionStatus.synchronizing
        : KitchenTicketSyncSessionStatus.disconnected;
    if (_transportConnected) _error = null;
    var applied = 0;
    var rounds = 0;
    try {
      var checkpoint = await _checkpointPort.loadCheckpoint(
        trustedScopeId: trustedScopeId,
      );
      if (checkpoint == null || _bufferOverflowed) {
        final snapshot = await _loadAndApplySnapshot();
        checkpoint = snapshot.cursor;
        await _checkpointPort.replaceCheckpointAfterSnapshot(
          trustedScopeId: trustedScopeId,
          snapshotCursor: checkpoint,
        );
        _bufferOverflowed = false;
        _bufferedNotifications = 0;
      }
      var currentCursor = checkpoint!;

      while (rounds < maxRecoveryRounds) {
        rounds++;
        final recovery = await _recoveryRunner.recover(
          trustedScopeId: trustedScopeId,
          pageSize: pageSize,
          maxPages: maxPagesPerRound,
          applyEvent: (event) async {
            await _applyEvent(event);
            applied++;
          },
        );
        currentCursor = recovery.nextCursor;
        if (recovery.status == KitchenTicketSyncRecoveryStatus.cursorExpired) {
          final snapshot = await _loadAndApplySnapshot();
          await _checkpointPort.replaceCheckpointAfterSnapshot(
            trustedScopeId: trustedScopeId,
            snapshotCursor: snapshot.cursor,
          );
          _bufferedNotifications = 0;
          continue;
        }
        if (recovery.status == KitchenTicketSyncRecoveryStatus.checkpointConflict) {
          _status = KitchenTicketSyncSessionStatus.checkpointConflict;
          return _result(currentCursor, applied, rounds);
        }
        if (recovery.status == KitchenTicketSyncRecoveryStatus.pageLimitReached) {
          _status = KitchenTicketSyncSessionStatus.pageLimitReached;
          return _result(currentCursor, applied, rounds);
        }

        final head = await _replayPort.currentCursor(trustedScopeId: trustedScopeId);
        if (head.trustedScopeId != trustedScopeId || head.position < currentCursor.position) {
          throw StateError('Kitchen journal head regressed or belongs to another scope.');
        }
        if (_bufferOverflowed) {
          final snapshot = await _loadAndApplySnapshot();
          await _checkpointPort.replaceCheckpointAfterSnapshot(
            trustedScopeId: trustedScopeId,
            snapshotCursor: snapshot.cursor,
          );
          _bufferOverflowed = false;
          _bufferedNotifications = 0;
          continue;
        }
        if (head.position > currentCursor.position || _bufferedNotifications > 0) {
          _bufferedNotifications = 0;
          continue;
        }
        if (!_transportConnected) {
          _status = KitchenTicketSyncSessionStatus.disconnected;
          return _result(currentCursor, applied, rounds);
        }
        _status = KitchenTicketSyncSessionStatus.live;
        return _result(currentCursor, applied, rounds);
      }
      _status = KitchenTicketSyncSessionStatus.pageLimitReached;
      return _result(currentCursor, applied, rounds);
    } catch (error) {
      _error = error;
      _status = KitchenTicketSyncSessionStatus.failed;
      rethrow;
    }
  }

  Future<KitchenTicketSyncSnapshot> _loadAndApplySnapshot() async {
    final snapshot = await _snapshotPort.loadSnapshot(
      trustedScopeId: trustedScopeId,
    );
    if (snapshot.cursor.trustedScopeId != trustedScopeId) {
      throw StateError('Kitchen snapshot cursor belongs to another scope.');
    }
    await _applySnapshot(snapshot);
    return snapshot;
  }

  KitchenTicketSyncSessionResult _result(
    KitchenTicketSyncCursor cursor,
    int applied,
    int rounds,
  ) => KitchenTicketSyncSessionResult(
    status: _status,
    cursor: cursor,
    eventsApplied: applied,
    recoveryRounds: rounds,
  );

  /// Re-establish the transport subscription before reconciling the journal.
  ///
  /// Concurrent reconnect requests share one operation. This prevents a burst
  /// of transport error/done signals from creating overlapping subscriptions
  /// or competing snapshot/checkpoint recovery generations. Retry scheduling
  /// remains host-owned; this method never starts an unbounded retry loop.
  Future<KitchenTicketSyncSessionResult> reconnect({String? stationId}) {
    if (_disposed) {
      return Future.error(StateError('Kitchen sync session is disposed.'));
    }
    final active = _reconnecting;
    if (active != null) return active;
    late final Future<KitchenTicketSyncSessionResult> run;
    run = _serializeLifecycle(() => _reconnect(stationId: stationId)).whenComplete(() {
      if (identical(_reconnecting, run)) _reconnecting = null;
    });
    _reconnecting = run;
    return run;
  }

  Future<KitchenTicketSyncSessionResult> _reconnect({String? stationId}) async {
    _status = KitchenTicketSyncSessionStatus.reconnecting;
    // Drain the old recovery operation before establishing a new transport.
    // This prevents two lifecycle generations from racing snapshot apply or
    // checkpoint replacement for the same trusted scope.
    await _stop(finalStatus: KitchenTicketSyncSessionStatus.reconnecting);
    if (_disposed) throw StateError('Kitchen sync session is disposed.');
    _status = KitchenTicketSyncSessionStatus.reconnecting;
    return _start(stationId: stationId);
  }

  Future<void> stop() =>
      _serializeLifecycle(() => _stop(finalStatus: KitchenTicketSyncSessionStatus.stopped));

  Future<void> _stop({required KitchenTicketSyncSessionStatus finalStatus}) async {
    _started = false;
    _transportConnected = false;
    await _subscription?.cancel();
    await _wakeupSubscription?.cancel();
    _subscription = null;
    _wakeupSubscription = null;
    // Let an in-flight idempotent apply/checkpoint step finish before
    // reporting stopped. No queued notification may start another recovery.
    final running = _running;
    if (running != null) {
      try {
        await running;
      } catch (_) {
        // The caller can inspect [error]; stop still completes deterministically.
      }
    }
    _bufferedNotifications = 0;
    _bufferOverflowed = false;
    _status = finalStatus;
  }

  Future<void> dispose() {
    if (_disposed) return _lifecycleTail;
    // Fence callbacks and reject newly submitted operations immediately, then
    // queue teardown behind any lifecycle transition already in progress.
    _disposed = true;
    return _serializeLifecycle(() => _stop(finalStatus: KitchenTicketSyncSessionStatus.stopped));
  }

  /// A small FIFO lifecycle gate. The tail itself never completes with an
  /// error, so one failed transition cannot poison later cleanup operations.
  Future<T> _serializeLifecycle<T>(Future<T> Function() operation) {
    final result = _lifecycleTail.then((_) => operation());
    _lifecycleTail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }
}
