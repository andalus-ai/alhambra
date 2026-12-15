import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/kitchen_ticket.dart';
import '../models/kitchen_ticket_query.dart';
import '../models/kitchen_ticket_queue.dart';
import '../models/kitchen_ticket_sync.dart';
import '../models/kitchen_ticket_sync_replay.dart';
import '../models/kitchen_ticket_sync_snapshot.dart';
import 'kitchen_board_controller.dart';

/// Connection state for the optional kitchen realtime integration.
enum KitchenBoardSyncStatus { stopped, connecting, connected, reconnecting, error }

/// Applies committed ticket snapshots with race-free snapshot/subscription
/// handoff, bounded event deduplication and per-ticket monotonic versions.
/// The host owns transport, authentication, durable cursors and retry policy.
class KitchenBoardSyncCoordinator extends ChangeNotifier {
  KitchenBoardSyncCoordinator({
    required this.controller,
    required KitchenTicketQueryPort queryPort,
    required KitchenTicketSyncPort syncPort,
    required this.trustedScopeId,
    this.snapshotPort,
    this.eventIdCacheLimit = 2048,
    this.maxBufferedEvents = 4096,
  }) : _queryPort = queryPort,
       _syncPort = syncPort {
    if (eventIdCacheLimit < 1) {
      throw ArgumentError.value(eventIdCacheLimit, 'eventIdCacheLimit');
    }
    if (maxBufferedEvents < 1) {
      throw ArgumentError.value(maxBufferedEvents, 'maxBufferedEvents');
    }
  }

  final KitchenBoardController controller;
  final KitchenTicketQueryPort _queryPort;
  final KitchenTicketSyncPort _syncPort;
  final String trustedScopeId;
  final KitchenTicketSyncSnapshotPort? snapshotPort;
  KitchenTicketSyncCursor? _snapshotCursor;
  final int eventIdCacheLimit;
  final int maxBufferedEvents;
  final Map<String, int> _seenEventIds = {};
  final List<KitchenTicketSyncEvent> _bufferedEvents = [];
  StreamSubscription<KitchenTicketSyncEvent>? _subscription;
  KitchenBoardSyncStatus _status = KitchenBoardSyncStatus.stopped;
  Object? _error;
  bool _disposed = false;
  bool _snapshotReady = false;
  bool _bufferOverflowed = false;
  int _generation = 0;

  KitchenBoardSyncStatus get status => _status;
  Object? get error => _error;

  /// Subscribes first, buffers notifications during the durable snapshot,
  /// then applies the snapshot and replays buffered events. This closes the
  /// otherwise-lost-event window between snapshot completion and subscription.
  Future<bool> start() async {
    if (_disposed) return false;
    final generation = ++_generation;
    await _cancelSubscription();
    if (_disposed || generation != _generation) return false;
    _snapshotReady = false;
    _bufferOverflowed = false;
    _bufferedEvents.clear();
    _setStatus(KitchenBoardSyncStatus.connecting);
    try {
      final stationId = controller.selectedStationId;
      _subscription = _syncPort.watchTickets(
        trustedScopeId: trustedScopeId,
      ).listen(
        (event) => _receiveEvent(event, generation),
        onError: (Object error, StackTrace stack) {
          if (_disposed || generation != _generation) return;
          _error = error;
          _setStatus(KitchenBoardSyncStatus.reconnecting);
          unawaited(_recover(generation));
        },
        onDone: () {
          if (_disposed || generation != _generation) return;
          _error = StateError('Kitchen ticket subscription ended.');
          _setStatus(KitchenBoardSyncStatus.reconnecting);
        },
      );

      final snapshot = snapshotPort == null ? null : await snapshotPort!.loadSnapshot(
        trustedScopeId: trustedScopeId, stationId: stationId,
      );
      final tickets = snapshot == null
          ? await _queryPort.listTickets(trustedScopeId: trustedScopeId, stationId: stationId)
          : snapshot.tickets;
      if (_disposed || generation != _generation) return false;
      if (snapshot != null) {
        if (snapshot.cursor.trustedScopeId != trustedScopeId) throw StateError('Kitchen snapshot cursor belongs to another scope.');
        _snapshotCursor = snapshot.cursor;
      } else {
        _snapshotCursor = null;
      }
      _applySnapshot(tickets);
      _snapshotReady = true;
      final pending = List<KitchenTicketSyncEvent>.of(_bufferedEvents);
      _bufferedEvents.clear();
      for (final event in pending) {
        if (_isAfterSnapshotCursor(event)) _applyEvent(event);
      }
      if (_bufferOverflowed) {
        _bufferOverflowed = false;
        await _refreshAfterGap(generation);
        if (_disposed || generation != _generation) return false;
      }
      _error = null;
      _setStatus(KitchenBoardSyncStatus.connected);
      return true;
    } catch (error) {
      if (!_disposed && generation == _generation) {
        _snapshotReady = true;
        _bufferedEvents.clear();
        _error = error;
        _setStatus(KitchenBoardSyncStatus.error);
      }
      return false;
    }
  }

  /// Call after a transport reconnect or host network-state transition.
  Future<bool> reconnect() async {
    if (_disposed) return false;
    _setStatus(KitchenBoardSyncStatus.reconnecting);
    return start();
  }

  void _receiveEvent(KitchenTicketSyncEvent event, int generation) {
    if (_disposed || generation != _generation) return;
    if (!_snapshotReady) {
      if (_bufferedEvents.length >= maxBufferedEvents) {
        _bufferOverflowed = true;
        _bufferedEvents.clear();
      } else if (!_bufferOverflowed) {
        _bufferedEvents.add(event);
      }
      return;
    }
    _applyEvent(event);
  }

  Future<void> _recover(int generation) async {
    await _refreshAfterGap(generation);
  }

  Future<void> _refreshAfterGap(int generation) async {
    if (_disposed || generation != _generation) return;
    // Treat every refresh as a new snapshot/subscription handoff. Events
    // arriving while the read is in flight must not race the snapshot merge.
    _snapshotReady = false;
    _bufferedEvents.clear();
    _bufferOverflowed = false;
    try {
      final stationId = controller.selectedStationId;
      final snapshotAdapter = snapshotPort;
      final snapshot = snapshotAdapter == null ? null : await snapshotAdapter.loadSnapshot(
        trustedScopeId: trustedScopeId, stationId: stationId,
      );
      final tickets = snapshot == null
          ? await _queryPort.listTickets(trustedScopeId: trustedScopeId, stationId: stationId)
          : snapshot.tickets;
      if (_disposed || generation != _generation) return;
      if (snapshot != null) {
        if (snapshot.cursor.trustedScopeId != trustedScopeId) {
          throw StateError('Kitchen snapshot cursor belongs to another scope.');
        }
        _snapshotCursor = snapshot.cursor;
      }
      _applySnapshot(tickets);
      _snapshotReady = true;
      final pending = List<KitchenTicketSyncEvent>.of(_bufferedEvents);
      _bufferedEvents.clear();
      if (_bufferOverflowed) {
        _bufferOverflowed = false;
        _error = StateError('Kitchen sync buffer overflowed during snapshot refresh.');
        _setStatus(KitchenBoardSyncStatus.reconnecting);
        return;
      }
      for (final event in pending) {
        if (_isAfterSnapshotCursor(event)) _applyEvent(event);
      }
      _error = null;
      if (_subscription != null) _setStatus(KitchenBoardSyncStatus.connected);
    } catch (error) {
      if (_disposed || generation != _generation) return;
      _snapshotReady = true;
      _bufferedEvents.clear();
      _error = error;
      _setStatus(KitchenBoardSyncStatus.error);
    }
  }

  /// Snapshot rows are authoritative unless the board already has a newer
  /// committed version received while the read was in flight.
  void _applySnapshot(List<KitchenTicket> snapshot) {
    final currentById = {
      for (final ticket in controller.queue.tickets) ticket.id: ticket,
    };
    final merged = snapshot.map((ticket) {
      final current = currentById[ticket.id];
      return current != null && current.stateVersion > ticket.stateVersion
          ? current
          : ticket;
    }).toList(growable: false);
    controller.updateData(
      queue: KitchenTicketQueue(tickets: merged, now: controller.queue.now),
    );
  }

  bool _isAfterSnapshotCursor(KitchenTicketSyncEvent event) {
    final cursor = _snapshotCursor;
    final position = event.cursorPosition;
    return cursor == null || position == null || position > cursor.position;
  }

  void _applyEvent(KitchenTicketSyncEvent event) {
    if (_disposed || event.trustedScopeId != trustedScopeId || !_isAfterSnapshotCursor(event)) return;
    if (event.eventId.trim().isEmpty ||
        event.eventId != event.eventId.trim() ||
        _seenEventIds.containsKey(event.eventId)) {
      return;
    }
    _rememberEvent(event.eventId);

    final stationId = controller.selectedStationId;
    if (stationId != null && event.ticket.stationId != stationId) return;

    final tickets = controller.queue.tickets.toList(growable: false);
    final index = tickets.indexWhere((ticket) => ticket.id == event.ticket.id);
    if (index >= 0) {
      final current = tickets[index];
      if (event.ticket.stateVersion <= current.stateVersion) return;
      if (event.ticket.stateVersion > current.stateVersion + 1) {
        unawaited(_refreshAfterGap(_generation));
        return;
      }
      final updated = tickets.toList(growable: true)..[index] = event.ticket;
      controller.updateData(
        queue: KitchenTicketQueue(tickets: updated, now: controller.queue.now),
      );
      return;
    }

    if (event.ticket.stateVersion != 0) {
      unawaited(_refreshAfterGap(_generation));
      return;
    }
    controller.updateData(
      queue: KitchenTicketQueue(
        tickets: [...tickets, event.ticket],
        now: controller.queue.now,
      ),
    );
  }

  void _rememberEvent(String eventId) {
    _seenEventIds[eventId] = 1;
    while (_seenEventIds.length > eventIdCacheLimit) {
      _seenEventIds.remove(_seenEventIds.keys.first);
    }
  }

  Future<void> stop() async {
    if (_disposed) return;
    ++_generation;
    _snapshotReady = false;
    _bufferedEvents.clear();
    await _cancelSubscription();
    _setStatus(KitchenBoardSyncStatus.stopped);
  }

  Future<void> _cancelSubscription() async {
    final subscription = _subscription;
    _subscription = null;
    await subscription?.cancel();
  }

  void _setStatus(KitchenBoardSyncStatus value) {
    if (_disposed) return;
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _snapshotReady = false;
    _bufferedEvents.clear();
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }
}
