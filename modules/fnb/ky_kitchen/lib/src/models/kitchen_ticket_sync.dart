import 'kitchen_ticket.dart';

/// A complete, scope-bound ticket snapshot emitted after a durable commit.
///
/// Events are notifications, not commands. Consumers must still reconcile
/// [ticket.stateVersion] and may refresh the durable query after a gap.
class KitchenTicketSyncEvent {
  const KitchenTicketSyncEvent({
    required this.eventId,
    required this.trustedScopeId,
    required this.ticket,
    required this.occurredAt,
  });

  final String eventId;
  final String trustedScopeId;
  final KitchenTicket ticket;
  final DateTime occurredAt;
}

/// Host-provided realtime transport. Implementations should emit committed
/// snapshots, support cancellation, and resume from a durable cursor where
/// their transport supports it. Authentication and scope authorization remain
/// host responsibilities.
abstract interface class KitchenTicketSyncPort {
  Stream<KitchenTicketSyncEvent> watchTickets({
    required String trustedScopeId,
    String? stationId,
  });
}
