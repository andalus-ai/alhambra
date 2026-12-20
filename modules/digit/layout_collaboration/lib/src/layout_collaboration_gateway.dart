import 'dart:async';

import 'package:alhambra_layout_core/layout_core.dart';

import 'layout_collaboration_models.dart';
import 'layout_collaboration_cursor.dart';
import 'layout_collaboration_replay.dart';

/// Host adapter boundary for realtime presence, lease coordination and change
/// notifications. Implementations own transport, authentication and tenancy.
abstract interface class LayoutCollaborationGateway {
  Stream<LayoutCollaborationChange> watchChanges(String documentId);
  Future<LayoutPresenceSnapshot> loadPresence(String documentId);
  Future<void> publishPresence(String documentId, LayoutEditorPresence presence);
  Future<LayoutEditLease?> acquireLease(LayoutEditLeaseRequest request);

  /// Must atomically verify owner/session and the current fencing token.
  Future<LayoutEditLease?> renewLease(
    LayoutEditLease currentLease, {
    required Duration requestedTtl,
  });

  /// Must atomically verify owner/session and fencing token before release.
  Future<void> releaseLease(LayoutEditLease lease);
  Future<LayoutEditLease?> readLease(LayoutMetadataAssetReference asset);
}


/// Optional atomic publication port for hosts that support collaborative edits.
///
/// Implementations must verify tenant/document authorization, current lease
/// owner and fencing token, expected asset version/revision, idempotency key,
/// and immutable content digest in the same transaction as the durable
/// publication and event/outbox append. A check-then-write sequence is unsafe.
abstract interface class LayoutFencedPublicationGateway {
  Future<LayoutFencedPublicationResult> publishFenced(
    LayoutFencedPublicationRequest request,
  );
}

/// Lifecycle of one document collaboration connection.
enum LayoutCollaborationConnectionState {
  idle,
  connecting,
  connected,
  reconnectRequired,
  closed,
}

/// Coordinates one editor session over a host-provided gateway.
///
/// No timers or local clock are used. The host schedules renewals and supplies
/// authoritative UTC time. Reconnect subscribes before loading snapshots so
/// events arriving during snapshot refresh are not missed.
final class LayoutCollaborationSession {
  LayoutCollaborationSession({
    required LayoutCollaborationGateway gateway,
    required this.participantId,
    required this.sessionId,
    this.maxRememberedChangeIds = 512,
  }) : _gateway = gateway,
       _eventCursor = LayoutCollaborationEventCursor(
         maxRememberedEvents: maxRememberedChangeIds,
       ) {
    if (participantId.trim().isEmpty || sessionId.trim().isEmpty) {
      throw ArgumentError('Participant and session IDs are required.');
    }
    if (maxRememberedChangeIds <= 0) {
      throw ArgumentError.value(maxRememberedChangeIds, 'maxRememberedChangeIds');
    }
  }

  final LayoutCollaborationGateway _gateway;
  final String participantId;
  final String sessionId;
  final int maxRememberedChangeIds;
  final Map<String, LayoutEditLease> _leases = {};
  final Set<String> _busyLeaseKeys = {};
  final Set<String> _seenChangeIds = {};
  final List<String> _changeIdOrder = [];
  final Set<Future<void>> _inFlight = {};
  final List<LayoutCollaborationChange> _bufferedChanges = [];
  bool _sequenceMode = false;
  final LayoutCollaborationEventCursor _eventCursor;
  final List<LayoutCollaborationSequencedEvent> _bufferedSequencedEvents = [];
  StreamSubscription<LayoutCollaborationSequencedEvent>? _sequencedSubscription;
  bool _sequencedSnapshotReady = false;
  int _snapshotEventCheckpoint = 0;
  final _stateController =
      StreamController<LayoutCollaborationConnectionState>.broadcast();
  final _changeController =
      StreamController<LayoutCollaborationChange>.broadcast();

  StreamSubscription<LayoutCollaborationChange>? _subscription;
  LayoutCollaborationConnectionState _state =
      LayoutCollaborationConnectionState.idle;
  LayoutPresenceSnapshot? _presence;
  String? _documentId;
  int _epoch = 0;
  Future<void>? _closeFuture;

  LayoutCollaborationConnectionState get state => _state;
  LayoutPresenceSnapshot? get presence => _presence;
  Map<String, LayoutEditLease> get heldLeases => Map.unmodifiable(_leases);
  Stream<LayoutCollaborationConnectionState> get states => _stateController.stream;
  Stream<LayoutCollaborationChange> get changes => _changeController.stream;

  Future<LayoutPresenceSnapshot> connect({
    required String documentId,
    required LayoutEditorPresence initialPresence,
    int? initialChangeSequence,
  }) {
    _ensureNotClosed();
    if (_state != LayoutCollaborationConnectionState.idle) {
      throw StateError('Connect is only valid for an idle session.');
    }
    _validatePresenceIdentity(initialPresence);
    if (documentId.trim().isEmpty) {
      throw ArgumentError.value(documentId, 'documentId');
    }
    _documentId = documentId;
    _sequenceMode = initialChangeSequence != null;
    if (initialChangeSequence != null &&
        _gateway is! LayoutSequencedCollaborationGateway) {
      _eventCursor.establishSnapshotCheckpoint(initialChangeSequence);
      _snapshotEventCheckpoint = initialChangeSequence;
    }
    _bufferedChanges.clear();
    final epoch = _epoch;
    _setState(LayoutCollaborationConnectionState.connecting);
    return _track(() async {
      try {
        _subscribe(epoch);
        await _gateway.publishPresence(documentId, initialPresence);
        _ensureCurrent(epoch);
        final snapshot = await _loadAndInstallSnapshot(epoch);
        _ensureCurrent(epoch);
        _setState(LayoutCollaborationConnectionState.connected);
        _drainBufferedChanges();
        return snapshot;
      } catch (_) {
        if (epoch == _epoch && _state != LayoutCollaborationConnectionState.closed) {
          await _subscription?.cancel();
          await _sequencedSubscription?.cancel();
          _subscription = null;
          _sequencedSubscription = null;
          _setState(LayoutCollaborationConnectionState.reconnectRequired);
        }
        rethrow;
      }
    });
  }

  Future<LayoutPresenceSnapshot> refreshPresence() {
    _ensureConnected();
    final epoch = _epoch;
    return _track(() async {
      final snapshot = await _gateway.loadPresence(_documentId!);
      _ensureCurrentConnected(epoch);
      _acceptSnapshot(snapshot);
      return snapshot;
    });
  }

  Future<void> publishPresence(LayoutEditorPresence presence) {
    _ensureConnected();
    _validatePresenceIdentity(presence);
    final epoch = _epoch;
    return _track(() async {
      await _gateway.publishPresence(_documentId!, presence);
      _ensureCurrentConnected(epoch);
    });
  }

  Future<LayoutEditLease> acquireLease({
    required LayoutMetadataAssetReference asset,
    required Duration requestedTtl,
    required DateTime nowUtc,
  }) {
    _ensureConnected();
    asset.validate();
    _requireUtc(nowUtc, 'nowUtc');
    final key = _assetKey(asset);
    final request = LayoutEditLeaseRequest(
      asset: asset,
      participantId: participantId,
      sessionId: sessionId,
      requestedTtl: requestedTtl,
    ).validated();
    if (_leases.containsKey(key) || !_busyLeaseKeys.add(key)) {
      throw StateError('This session already holds or is acquiring a lease for $key.');
    }
    final epoch = _epoch;
    return _track(() async {
      LayoutEditLease? acquired;
      try {
        acquired = await _gateway.acquireLease(request);
        if (acquired == null) {
          throw StateError('The asset lease is owned by another editor.');
        }
        _validateOwnedLease(acquired, asset, nowUtc);
        _ensureCurrentConnected(epoch);
        if (_leases.containsKey(key)) {
          throw StateError('A lease for $key was registered by another operation.');
        }
        _leases[key] = acquired;
        return acquired;
      } catch (_) {
        if (acquired != null &&
            (epoch != _epoch ||
                _state != LayoutCollaborationConnectionState.connected ||
                !_leases.containsKey(key))) {
          try {
            await _gateway.releaseLease(acquired);
          } catch (_) {
            // The host lease expires naturally if best-effort cleanup fails.
          }
        }
        rethrow;
      } finally {
        _busyLeaseKeys.remove(key);
      }
    });
  }

  Future<LayoutEditLease> renewLease({
    required LayoutMetadataAssetReference asset,
    required Duration requestedTtl,
    required DateTime nowUtc,
  }) {
    _ensureConnected();
    asset.validate();
    _requireUtc(nowUtc, 'nowUtc');
    if (requestedTtl <= Duration.zero) {
      throw ArgumentError.value(requestedTtl, 'requestedTtl');
    }
    final key = _assetKey(asset);
    if (!_busyLeaseKeys.add(key)) {
      throw StateError('A lease operation is already running for $key.');
    }
    final current = _leases[key];
    if (current == null) {
      _busyLeaseKeys.remove(key);
      throw StateError('This session does not hold a lease for $key.');
    }
    if (!current.isActiveAt(nowUtc)) {
      _leases.remove(key);
      _busyLeaseKeys.remove(key);
      throw StateError('The local lease has expired; reacquire before editing.');
    }
    final epoch = _epoch;
    return _track(() async {
      LayoutEditLease? renewedLease;
      try {
        renewedLease = await _gateway.renewLease(
          current,
          requestedTtl: requestedTtl,
        );
        _ensureCurrentConnected(epoch);
        final renewed = renewedLease;
        if (renewed == null) {
          _leases.remove(key);
          throw StateError('Lease renewal was rejected by the host.');
        }
        _validateOwnedLease(renewed, asset, nowUtc);
        if (renewed.fencingToken != current.fencingToken ||
            !renewed.expiresAt.isAfter(current.expiresAt)) {
          _leases.remove(key);
          throw StateError('Renewal changed fencing ownership or did not extend expiry.');
        }
        if (!identical(_leases[key], current)) {
          throw StateError('The tracked lease changed while renewal was in flight.');
        }
        _leases[key] = renewed;
        return renewed;
      } catch (_) {
        if (epoch != _epoch || _state != LayoutCollaborationConnectionState.connected) {
          _leases.remove(key);
          final lateLease = renewedLease;
          if (lateLease != null &&
              lateLease.isOwnedBy(participantId, sessionId) &&
              lateLease.fencingToken == current.fencingToken) {
            try {
              await _gateway.releaseLease(lateLease);
            } catch (_) {
              // The host lease expires naturally if best-effort cleanup fails.
            }
          }
        }
        rethrow;
      } finally {
        _busyLeaseKeys.remove(key);
      }
    });
  }

  Future<void> releaseLease(LayoutMetadataAssetReference asset) {
    _ensureNotClosed();
    asset.validate();
    final key = _assetKey(asset);
    if (!_busyLeaseKeys.add(key)) {
      throw StateError('A lease operation is already running for $key.');
    }
    final lease = _leases[key];
    if (lease == null) {
      _busyLeaseKeys.remove(key);
      return Future<void>.value();
    }
    return _track(() async {
      try {
        await _gateway.releaseLease(lease);
        if (identical(_leases[key], lease)) {
          // A successful host release remains successful even if close began
          // while the gateway call was pending; do not release it twice.
          _leases.remove(key);
        }
      } finally {
        _busyLeaseKeys.remove(key);
      }
    });
  }

  /// Re-establishes the event stream and reloads presence plus every locally
  /// held lease. A lease is retained only if owner, asset version, fencing
  /// token and server expiry still match.
  Future<LayoutPresenceSnapshot> reconnect({
    required DateTime nowUtc,
    int? snapshotChangeSequence,
  }) {
    _ensureNotClosed();
    if (_state != LayoutCollaborationConnectionState.connected &&
        _state != LayoutCollaborationConnectionState.reconnectRequired) {
      throw StateError('Reconnect requires a previously connected session.');
    }
    _requireUtc(nowUtc, 'nowUtc');
    if (_documentId == null) {
      throw StateError('Connect must complete before reconnect.');
    }

    // A new epoch fences callbacks and gateway results from the old stream.
    final epoch = ++_epoch;
    _bufferedChanges.clear();
    _setState(LayoutCollaborationConnectionState.connecting);
    return _track(() async {
      try {
        await _subscription?.cancel();
        await _sequencedSubscription?.cancel();
        _ensureCurrent(epoch);
        _subscription = null;
        _sequencedSubscription = null;
        _subscribe(epoch);

        final snapshot = await _recoverSequencedStream(epoch);
        _ensureCurrent(epoch);
        if (_sequenceMode &&
            _gateway is! LayoutSequencedCollaborationGateway) {
          if (snapshotChangeSequence == null) {
            throw ArgumentError('Sequence-mode reconnect requires an authoritative snapshot checkpoint.');
          }
          _eventCursor.establishSnapshotCheckpoint(snapshotChangeSequence);
          _snapshotEventCheckpoint = snapshotChangeSequence;
        }

        for (final entry
            in List<MapEntry<String, LayoutEditLease>>.of(_leases.entries)) {
          final current = entry.value;
          final authoritative = await _gateway.readLease(current.asset);
          _ensureCurrent(epoch);
          if (authoritative == null ||
              !authoritative.isOwnedBy(participantId, sessionId) ||
              authoritative.fencingToken != current.fencingToken ||
              _assetKey(authoritative.asset) != entry.key ||
              !authoritative.isActiveAt(nowUtc)) {
            _leases.remove(entry.key);
          } else {
            _leases[entry.key] = authoritative;
          }
        }

        _ensureCurrent(epoch);
        _setState(LayoutCollaborationConnectionState.connected);
        _drainBufferedChanges();
        return snapshot;
      } catch (_) {
        if (epoch == _epoch &&
            _state != LayoutCollaborationConnectionState.closed) {
          await _subscription?.cancel();
          await _sequencedSubscription?.cancel();
          _subscription = null;
          _sequencedSubscription = null;
          _sequencedSnapshotReady = false;
          _bufferedSequencedEvents.clear();
          _setState(LayoutCollaborationConnectionState.reconnectRequired);
        }
        rethrow;
      }
    });
  }

  /// Closes the session once. State changes synchronously so new work is
  /// rejected before pending gateway operations are drained.
  Future<void> close() {
    if (_closeFuture != null) return _closeFuture!;
    if (_state == LayoutCollaborationConnectionState.closed) {
      return Future<void>.value();
    }
    _epoch++;
    _setState(LayoutCollaborationConnectionState.closed);
    _closeFuture = _finishClose();
    return _closeFuture!;
  }

  Future<void> _finishClose() async {
    // Pending acquire/renew operations observe the epoch change and settle
    // before the final lease snapshot is released.
    await Future.wait(_inFlight.toList().map((future) => future.catchError((_) {})));
    Object? firstError;
    for (final lease in List<LayoutEditLease>.of(_leases.values)) {
      try {
        await _gateway.releaseLease(lease);
      } catch (error) {
        firstError ??= error;
      }
    }
    _leases.clear();
    _busyLeaseKeys.clear();
    await _subscription?.cancel();
    _subscription = null;
    await _sequencedSubscription?.cancel();
    _sequencedSubscription = null;
    if (!_stateController.isClosed) await _stateController.close();
    if (!_changeController.isClosed) await _changeController.close();
    if (firstError != null) {
      Error.throwWithStackTrace(firstError, StackTrace.current);
    }
  }

  Future<T> _track<T>(Future<T> Function() operation) {
    final done = Completer<void>();
    _inFlight.add(done.future);
    return Future<T>.sync(operation).whenComplete(() {
      _inFlight.remove(done.future);
      done.complete();
    });
  }

  void _subscribe(int epoch) {
    if (_gateway case final LayoutSequencedCollaborationGateway sequenced) {
      _sequencedSnapshotReady = false;
      _bufferedSequencedEvents.clear();
      _sequencedSubscription = sequenced.watchSequencedChanges(_documentId!).listen(
        (event) {
          if (epoch == _epoch) _onSequencedEvent(event);
        },
        onError: (Object _, StackTrace __) {
          if (epoch == _epoch && _state != LayoutCollaborationConnectionState.closed) {
            _requireSequencedRecovery();
          }
        },
        onDone: () {
          if (epoch == _epoch && _state != LayoutCollaborationConnectionState.closed) {
            _requireSequencedRecovery();
          }
        },
        cancelOnError: false,
      );
      return;
    }
    _subscription = _gateway.watchChanges(_documentId!).listen(
      (change) {
        if (epoch == _epoch) _onChange(change);
      },
      onError: (Object _, StackTrace __) {
        if (epoch == _epoch && _state != LayoutCollaborationConnectionState.closed) {
          _setState(LayoutCollaborationConnectionState.reconnectRequired);
        }
      },
      onDone: () {
        if (epoch == _epoch && _state != LayoutCollaborationConnectionState.closed) {
          _setState(LayoutCollaborationConnectionState.reconnectRequired);
        }
      },
      cancelOnError: false,
    );
  }

  /// Recovers from the last accepted cursor when the host supports bounded
  /// replay. Otherwise installs a new authoritative snapshot/checkpoint.
  Future<LayoutPresenceSnapshot> _recoverSequencedStream(int epoch) async {
    final gateway = _gateway;
    if (gateway case final LayoutReplayableCollaborationGateway replayable) {
      final afterSequence = _eventCursor.lastSequence;
      if (afterSequence != null) {
        final replay = await replayable.replaySequencedChanges(
          _documentId!,
          afterSequence: afterSequence,
        );
        _ensureCurrent(epoch);
        if (replay.requestedAfterSequence != afterSequence) {
          throw StateError('Replay response does not match the requested cursor.');
        }
        if (replay.isAvailable) {
          // Presence is ephemeral and refreshed independently. Event
          // continuity is established by the replay's atomic watermark.
          final presence = await _gateway.loadPresence(_documentId!);
          _ensureCurrent(epoch);
          _acceptSnapshot(presence);
          for (final event in replay.events) {
            if (!_acceptSequencedEvent(event)) {
              throw StateError('Host replay is discontinuous; snapshot recovery is required.');
            }
          }
          _snapshotEventCheckpoint = replay.highWatermark;

          final buffered = List<LayoutCollaborationSequencedEvent>.of(
            _bufferedSequencedEvents,
          );
          _bufferedSequencedEvents.clear();
          _sequencedSnapshotReady = true;
          for (final event in buffered) {
            // Replay covers the entire range through highWatermark. Buffered
            // notifications in that range are overlap, not new changes.
            if (event.sequence <= replay.highWatermark) continue;
            if (!_acceptSequencedEvent(event)) {
              throw StateError('Live/replay handoff has a sequence gap.');
            }
          }
          return presence;
        }
        // Unavailable means no partial replay. Fall back to an atomic
        // snapshot/checkpoint before considering buffered live notifications.
      }
    }
    return _loadAndInstallSnapshot(epoch);
  }

  Future<LayoutPresenceSnapshot> _loadAndInstallSnapshot(int epoch) async {
    if (_gateway case final LayoutSequencedCollaborationGateway sequenced) {
      final result = await sequenced.loadSequencedSnapshot(_documentId!);
      _ensureCurrent(epoch);
      _acceptSnapshot(result.presence);
      _eventCursor.establishSnapshotCheckpoint(result.eventCheckpoint);
      _snapshotEventCheckpoint = result.eventCheckpoint;
      final buffered = List<LayoutCollaborationSequencedEvent>.of(
        _bufferedSequencedEvents,
      );
      _bufferedSequencedEvents.clear();
      _sequencedSnapshotReady = true;
      for (final event in buffered) {
        // The atomic snapshot already represents every event at or below
        // its checkpoint, even if the stream delivered those events first.
        if (event.sequence <= result.eventCheckpoint) continue;
        if (!_acceptSequencedEvent(event)) {
          throw StateError(
            'Sequenced collaboration stream is discontinuous; authoritative recovery is required.',
          );
        }
      }
      return result.presence;
    }
    final snapshot = await _gateway.loadPresence(_documentId!);
    _ensureCurrent(epoch);
    _acceptSnapshot(snapshot);
    return snapshot;
  }

  void _onSequencedEvent(LayoutCollaborationSequencedEvent event) {
    if (_state == LayoutCollaborationConnectionState.closed ||
        _state == LayoutCollaborationConnectionState.reconnectRequired) {
      return;
    }
    if (!_sequencedSnapshotReady) {
      if (_bufferedSequencedEvents.length >= maxRememberedChangeIds) {
        _requireSequencedRecovery();
        return;
      }
      _bufferedSequencedEvents.add(event);
      return;
    }
    _acceptSequencedEvent(event);
  }

  bool _acceptSequencedEvent(LayoutCollaborationSequencedEvent event) {
    if (event.sequence <= _snapshotEventCheckpoint) return true;
    final disposition = _eventCursor.observe(
      sequence: event.sequence,
      changeId: event.change.changeId,
    );
    switch (disposition) {
      case LayoutCollaborationCursorDisposition.accepted:
        _changeController.add(event.change);
        return true;
      case LayoutCollaborationCursorDisposition.duplicate:
        return true;
      case LayoutCollaborationCursorDisposition.gap:
      case LayoutCollaborationCursorDisposition.outOfOrder:
      case LayoutCollaborationCursorDisposition.uninitialized:
        _requireSequencedRecovery();
        return false;
    }
  }

  void _requireSequencedRecovery() {
    if (_state == LayoutCollaborationConnectionState.closed ||
        _state == LayoutCollaborationConnectionState.reconnectRequired) {
      return;
    }
    // Invalidate all pending work and stream callbacks from this connection.
    _epoch++;
    _sequencedSnapshotReady = false;
    _bufferedSequencedEvents.clear();
    _setState(LayoutCollaborationConnectionState.reconnectRequired);
    unawaited(_sequencedSubscription?.cancel());
    _sequencedSubscription = null;
  }

  void _onChange(LayoutCollaborationChange change) {
    if (_state == LayoutCollaborationConnectionState.closed) return;
    if (_state == LayoutCollaborationConnectionState.connecting) {
      _bufferedChanges.add(change);
      return;
    }
    if (_state != LayoutCollaborationConnectionState.connected) return;
    _processChange(change);
  }

  void _drainBufferedChanges() {
    final buffered = List<LayoutCollaborationChange>.of(_bufferedChanges);
    _bufferedChanges.clear();
    for (final change in buffered) {
      if (_state != LayoutCollaborationConnectionState.connected) break;
      _processChange(change);
    }
  }

  void _processChange(LayoutCollaborationChange change) {
    if (_sequenceMode) {
      final sequence = change.sequence;
      if (sequence == null) {
        _setState(LayoutCollaborationConnectionState.reconnectRequired);
        return;
      }
      final disposition = _eventCursor.observe(
        sequence: sequence,
        changeId: change.changeId,
      );
      switch (disposition) {
        case LayoutCollaborationCursorDisposition.accepted:
          break;
        case LayoutCollaborationCursorDisposition.duplicate:
          return;
        case LayoutCollaborationCursorDisposition.gap:
        case LayoutCollaborationCursorDisposition.outOfOrder:
        case LayoutCollaborationCursorDisposition.uninitialized:
          _setState(LayoutCollaborationConnectionState.reconnectRequired);
          return;
      }
    }
    if (!_seenChangeIds.add(change.changeId)) return;
    _changeIdOrder.add(change.changeId);
    if (_changeIdOrder.length > maxRememberedChangeIds) {
      _seenChangeIds.remove(_changeIdOrder.removeAt(0));
    }
    _changeController.add(change);
  }

  void _acceptSnapshot(LayoutPresenceSnapshot snapshot) {
    if (snapshot.documentId != _documentId) {
      throw StateError('Gateway returned presence for another document.');
    }
    _presence = snapshot;
  }

  void _validatePresenceIdentity(LayoutEditorPresence presence) {
    if (presence.participantId != participantId ||
        presence.sessionId != sessionId) {
      throw ArgumentError('Presence identity must match this session.');
    }
  }

  void _validateOwnedLease(
    LayoutEditLease lease,
    LayoutMetadataAssetReference asset,
    DateTime nowUtc,
  ) {
    lease.validated();
    if (_assetKey(lease.asset) != _assetKey(asset) ||
        !lease.isOwnedBy(participantId, sessionId) ||
        !lease.isActiveAt(nowUtc)) {
      throw StateError('Gateway returned a lease not owned by this active session.');
    }
  }

  void _ensureConnected() {
    _ensureNotClosed();
    if (_state != LayoutCollaborationConnectionState.connected) {
      throw StateError('Collaboration session is not connected.');
    }
  }

  void _ensureNotClosed() {
    if (_state == LayoutCollaborationConnectionState.closed) {
      throw StateError('Collaboration session is closed.');
    }
  }

  void _ensureCurrent(int epoch) {
    if (epoch != _epoch || _state == LayoutCollaborationConnectionState.closed) {
      throw StateError('Collaboration operation was superseded by lifecycle change.');
    }
  }

  void _ensureCurrentConnected(int epoch) {
    _ensureCurrent(epoch);
    if (_state != LayoutCollaborationConnectionState.connected) {
      throw StateError('Collaboration session is no longer connected.');
    }
  }

  void _setState(LayoutCollaborationConnectionState next) {
    _state = next;
    if (!_stateController.isClosed) _stateController.add(next);
  }

  static String _assetKey(LayoutMetadataAssetReference asset) =>
      '${asset.assetId}@${asset.version}';

  static void _requireUtc(DateTime value, String name) {
    if (!value.isUtc) throw ArgumentError('$name must be UTC.');
  }
}


/// One authoritative snapshot paired with the exact event-stream checkpoint
/// represented by that snapshot.
///
/// Hosts must load both values from one consistent read boundary. A presence
/// snapshot and a separately sampled sequence number are not an equivalent
/// contract because events committed between those reads can be lost.
final class LayoutCollaborationSequencedSnapshot {
  LayoutCollaborationSequencedSnapshot({
    required this.presence,
    required this.eventCheckpoint,
  }) {
    if (eventCheckpoint < 0) {
      throw ArgumentError.value(eventCheckpoint, 'eventCheckpoint');
    }
  }

  final LayoutPresenceSnapshot presence;
  final int eventCheckpoint;
}

/// A change notification carrying the host-assigned document sequence.
///
/// The sequence is scoped to the document stream, not generated by a client.
/// Notifications remain invalidation hints; consumers reload authorized state.
final class LayoutCollaborationSequencedEvent {
  LayoutCollaborationSequencedEvent({
    required this.sequence,
    required this.change,
  }) {
    if (sequence <= 0) {
      throw ArgumentError.value(sequence, 'sequence');
    }
  }

  final int sequence;
  final LayoutCollaborationChange change;
}

/// Optional stronger gateway contract for hosts that can guarantee ordered
/// event continuity and an atomic snapshot/checkpoint pair.
///
/// Existing [LayoutCollaborationGateway] implementations remain source
/// compatible and continue to provide best-effort invalidation notifications.
/// A host should implement this interface only when its storage/transport can
/// uphold the consistency contract documented by [loadSequencedSnapshot].
abstract interface class LayoutSequencedCollaborationGateway
    implements LayoutCollaborationGateway {
  /// Subscribe to host-sequenced events for [documentId].
  ///
  /// Events must retain their assigned sequence across retries and reconnects.
  /// The host must not silently renumber or omit committed events.
  Stream<LayoutCollaborationSequencedEvent> watchSequencedChanges(
    String documentId,
  );

  /// Atomically returns presence and the exact event checkpoint represented
  /// by that snapshot. The host may implement this with a transaction,
  /// consistent database snapshot, or an equivalent durable cursor boundary.
  Future<LayoutCollaborationSequencedSnapshot> loadSequencedSnapshot(
    String documentId,
  );
}
