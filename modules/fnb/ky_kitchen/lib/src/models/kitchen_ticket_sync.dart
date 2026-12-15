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
    this.cursorPosition,
  }) : assert(cursorPosition == null || cursorPosition >= 0);

  final String eventId;
  final String trustedScopeId;
  final KitchenTicket ticket;
  final DateTime occurredAt;

  /// Durable per-scope sequence assigned by the event journal, when present.
  /// Ephemeral transports may omit it but cannot support gap-free replay.
  final int? cursorPosition;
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
