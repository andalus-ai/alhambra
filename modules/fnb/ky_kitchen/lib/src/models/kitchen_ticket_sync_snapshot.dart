import 'kitchen_ticket.dart';
import 'kitchen_ticket_sync_replay.dart';

/// Ticket rows and the exact durable journal high-water mark for one
/// committed storage view.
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

/// Host-injected atomic snapshot boundary. Authorization remains host-owned.
abstract interface class KitchenTicketSyncSnapshotPort {
  Future<KitchenTicketSyncSnapshot> loadSnapshot({
    required String trustedScopeId,
    String? stationId,
  });
}
