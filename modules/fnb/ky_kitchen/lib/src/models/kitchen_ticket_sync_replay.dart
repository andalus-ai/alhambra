import 'kitchen_ticket_sync.dart';

/// Opaque, scope-bound position in a durable kitchen event stream.
///
/// [position] is monotonically increasing within [trustedScopeId]. A cursor
/// from another scope must never be accepted by a replay adapter.
class KitchenTicketSyncCursor {
  const KitchenTicketSyncCursor({
    required this.trustedScopeId,
    required this.position,
  }) : assert(position >= 0);

  final String trustedScopeId;
  final int position;

  @override
  bool operator ==(Object other) =>
      other is KitchenTicketSyncCursor &&
      other.trustedScopeId == trustedScopeId &&
      other.position == position;

  @override
  int get hashCode => Object.hash(trustedScopeId, position);
}

/// Result of replaying a bounded page after a durable cursor.
class KitchenTicketSyncReplayPage {
  KitchenTicketSyncReplayPage({
    required List<KitchenTicketSyncEvent> events,
    required this.nextCursor,
    required this.hasMore,
    required this.cursorExpired,
  }) : events = List<KitchenTicketSyncEvent>.unmodifiable(events) {
    var previousPosition = -1;
    for (final event in this.events) {
      if (event.trustedScopeId != nextCursor.trustedScopeId) {
        throw ArgumentError('Replay event scope does not match its cursor.');
      }
      final position = event.cursorPosition;
      if (position == null || position <= previousPosition ||
          position > nextCursor.position) {
        throw ArgumentError('Replay events require strictly increasing durable positions.');
      }
      previousPosition = position;
    }
    if (this.events.isNotEmpty &&
        this.events.last.cursorPosition != nextCursor.position) {
      throw ArgumentError('nextCursor must identify the last returned event.');
    }
    if (cursorExpired && events.isNotEmpty) {
      throw ArgumentError('An expired cursor cannot return a partial page.');
    }
    if (hasMore && events.isEmpty && !cursorExpired) {
      throw ArgumentError('A non-terminal replay page must make progress.');
    }
  }

  final List<KitchenTicketSyncEvent> events;
  final KitchenTicketSyncCursor nextCursor;
  final bool hasMore;
  final bool cursorExpired;
}

/// Durable replay boundary for recovering missed realtime notifications.
///
/// Implementations must enforce scope equality, return events in strictly
/// increasing cursor order, never skip retained events, and signal expired
/// cursors explicitly. They must not silently reset an expired cursor to the
/// latest position. Authentication and authorization remain host-owned.
abstract interface class KitchenTicketSyncReplayPort {
  Future<KitchenTicketSyncReplayPage> replayAfter({
    required String trustedScopeId,
    required KitchenTicketSyncCursor cursor,
    required int limit,
  });

  /// Returns the current durable high-water mark for the authorized scope.
  Future<KitchenTicketSyncCursor> currentCursor({
    required String trustedScopeId,
  });
}
