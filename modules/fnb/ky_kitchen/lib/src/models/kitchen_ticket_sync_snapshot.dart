import 'kitchen_ticket.dart';
import 'kitchen_ticket_sync_replay.dart';

/// A board snapshot and the journal cursor from the same committed view.
class KitchenTicketSyncSnapshot {
  KitchenTicketSyncSnapshot({
    required Iterable<KitchenTicket> tickets,
    required this.cursor,
    required this.capturedAt,
  }) : tickets = List<KitchenTicket>.unmodifiable(tickets);

  final List<KitchenTicket> tickets;
  final KitchenTicketSyncCursor cursor;
  final DateTime capturedAt;
}

/// Must return ticket rows and cursor atomically for one trusted scope.
abstract interface class KitchenTicketSyncSnapshotPort {
  Future<KitchenTicketSyncSnapshot> loadSnapshot({
    required String trustedScopeId,
    String? stationId,
  });
}
