import 'kitchen_ticket.dart';

/// Scope-filtered read contract for kitchen preparation tickets.
///
/// [trustedScopeId] must be resolved by the authenticated host. It is a
/// partition selector, not proof of authorization. Implementations must never
/// return tickets outside that scope.
abstract interface class KitchenTicketQueryPort {
  Future<List<KitchenTicket>> listTickets({
    required String trustedScopeId,
    String? orderId,
    String? stationId,
  });
}
