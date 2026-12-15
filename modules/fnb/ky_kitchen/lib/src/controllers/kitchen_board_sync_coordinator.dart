import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/kitchen_ticket.dart';
import '../models/kitchen_ticket_query.dart';
import '../models/kitchen_ticket_queue.dart';
import '../models/kitchen_ticket_sync.dart';
import 'kitchen_board_controller.dart';

/// Connection state for the optional kitchen realtime integration.
enum KitchenBoardSyncStatus { stopped, connecting, connected, reconnecting, error }

/// Applies committed ticket snapshots to a board with bounded deduplication
/// and per-ticket monotonic revision checks. The host owns transport,
/// authentication, durable cursors and retry/backoff policy.
class KitchenBoardSyncCoordinator extends ChangeNotifier {
  KitchenBoardSyncCoordinator({
    required this.controller,
    required KitchenTicketQueryPort queryPort,
    required KitchenTicketSyncPort syncPort,
    required this.trustedScopeId,
    this.eventIdCacheLimit = 2048,
  }) : _queryPort = queryPort,
       _syncPort = syncPort {
    if (eventIdCacheLimit < 1) {
      throw ArgumentError.value(eventIdCacheLimit, 'eventIdCacheLimit');
    }
  }

  final KitchenBoardController controller;
  final KitchenTicketQueryPort _queryPort;
  final KitchenTicketSyncPort _syncPort;
  final String trustedScopeId;
  final int eventIdCacheLimit;
  final Map<String, int> _seenEventIds = {};
  StreamSubscription<KitchenTicketSyncEvent>? _subscription;
  KitchenBoardSyncStatus _status = KitchenBoardSyncStatus.stopped;
  Object? _error;
  bool _disposed = false;
  int _generation = 0;

  KitchenBoardSyncStatus get status => _status;
  Object? get error => _error;

  /// Performs a durable snapshot before listening, preventing a cold board
  /// from depending on event history that may have expired.
  Future<bool> start() async {
    if (_disposed) return false;
    final generation = ++_generation;
    await _cancelSubscription();
    _setStatus(KitchenBoardSyncStatus.connecting);
    try {
      final tickets = await _queryPort.listTickets(
        trustedScopeId: trustedScopeId,
        stationId: controller.selectedStationId,
      );
      if (_disposed || generation != _generation) return false;
      controller.updateData(
        queue: KitchenTicketQueue(tickets: tickets, now: controller.queue.now),
      );
      _subscription = _syncPort.watchTickets(
        trustedScopeId: trustedScopeId,
        stationId: controller.selectedStationId,
      ).listen(
        _onEvent,
        onError: (Object error, StackTrace stack) {
          if (_disposed || generation != _generation) return;
          _error = error;
          _setStatus(KitchenBoardSyncStatus.reconnecting);
          // A stream error may have hidden events; repair from durable state.
          unawaited(_recover(generation));
        },
        onDone: () {
          if (_disposed || generation != _generation) return;
          _setStatus(KitchenBoardSyncStatus.reconnecting);
        },
      );
      _error = null;
      _setStatus(KitchenBoardSyncStatus.connected);
      return true;
    } catch (error) {
      if (!_disposed && generation == _generation) {
        _error = error;
        _setStatus(KitchenBoardSyncStatus.error);
      }
      return false;
    }
  }

  /// Call after a transport reconnect or host network-state transition.
  /// Re-snapshots before resubscribing so missed events are not lost.
  Future<bool> reconnect() async {
    if (_disposed) return false;
    _setStatus(KitchenBoardSyncStatus.reconnecting);
    return start();
  }

  Future<void> _recover(int generation) async {
    try {
      final tickets = await _queryPort.listTickets(
        trustedScopeId: trustedScopeId,
        stationId: controller.selectedStationId,
      );
      if (_disposed || generation != _generation) return;
      controller.updateData(
        queue: KitchenTicketQueue(tickets: tickets, now: controller.queue.now),
      );
    } catch (error) {
      if (!_disposed && generation == _generation) _error = error;
    }
  }

  void _onEvent(KitchenTicketSyncEvent event) {
    if (_disposed || event.trustedScopeId != trustedScopeId) return;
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
      // A missing revision means an event was lost or reordered. Do not
      // overwrite the board with a partial history; ask durable storage.
      if (event.ticket.stateVersion > current.stateVersion + 1) {
        unawaited(_refreshAfterGap());
        return;
      }
      final updated = tickets.toList(growable: true)..[index] = event.ticket;
      controller.updateData(
        queue: KitchenTicketQueue(tickets: updated, now: controller.queue.now),
      );
      return;
    }

    // A newly observed ticket starts at version zero. A later version means
    // the subscription began mid-stream; fetch the authoritative snapshot.
    if (event.ticket.stateVersion != 0) {
      unawaited(_refreshAfterGap());
      return;
    }
    controller.updateData(
      queue: KitchenTicketQueue(
        tickets: [...tickets, event.ticket],
        now: controller.queue.now,
      ),
    );
  }

  Future<void> _refreshAfterGap() async {
    try {
      final tickets = await _queryPort.listTickets(
        trustedScopeId: trustedScopeId,
        stationId: controller.selectedStationId,
      );
      if (_disposed) return;
      controller.updateData(
        queue: KitchenTicketQueue(tickets: tickets, now: controller.queue.now),
      );
    } catch (error) {
      if (_disposed) return;
      _error = error;
      _setStatus(KitchenBoardSyncStatus.error);
    }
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
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
  }
}
