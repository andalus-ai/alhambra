import 'kitchen_order_dispatch.dart';
import 'kitchen_ticket.dart';

/// Safe disposition for one incoming station ticket against persisted work.
enum KitchenOrderRevisionDisposition {
  create,
  sameRevisionReplay,
  replaceQueued,
  reviewInProgress,
  reviewClosed,
  rejectStale,
  reviewLegacy,
}

/// A decision for one station ticket; it never mutates persisted state.
class KitchenOrderRevisionDecision {
  const KitchenOrderRevisionDecision({
    required this.incoming,
    required this.existing,
    required this.disposition,
  });

  final KitchenTicket incoming;
  final KitchenTicket? existing;
  final KitchenOrderRevisionDisposition disposition;

  bool get requiresOperatorReview =>
      disposition == KitchenOrderRevisionDisposition.reviewInProgress ||
      disposition == KitchenOrderRevisionDisposition.reviewClosed ||
      disposition == KitchenOrderRevisionDisposition.reviewLegacy;

  bool get isRejected =>
      disposition == KitchenOrderRevisionDisposition.rejectStale;
}

/// A conservative plan for reconciling a newer accepted Commerce revision.
///
/// This is deliberately a planner, not a persistence adapter. The host must
/// compare canonical payloads for same-revision replays and apply decisions
/// transactionally under trusted tenant/workspace scope.
class KitchenOrderRevisionPlan {
  KitchenOrderRevisionPlan._({
    required this.orderId,
    required this.incomingRevision,
    required Iterable<KitchenOrderRevisionDecision> decisions,
    required Iterable<KitchenTicket> untouchedExistingTickets,
  })  : decisions = List.unmodifiable(decisions),
        untouchedExistingTickets = List.unmodifiable(untouchedExistingTickets);

  factory KitchenOrderRevisionPlan.create({
    required KitchenOrderDispatchBatch batch,
    required Iterable<KitchenTicket> existingTickets,
  }) {
    final existingById = <String, KitchenTicket>{};
    for (final ticket in existingTickets) {
      if (ticket.orderId != batch.orderId) continue;
      if (existingById.containsKey(ticket.id)) {
        throw ArgumentError('Duplicate persisted kitchen ticket ID: ${ticket.id}.');
      }
      existingById[ticket.id] = ticket;
    }

    final decisions = <KitchenOrderRevisionDecision>[];
    final incomingIds = <String>{};
    for (final incoming in batch.tickets) {
      incomingIds.add(incoming.id);
      final existing = existingById[incoming.id];
      decisions.add(KitchenOrderRevisionDecision(
        incoming: incoming,
        existing: existing,
        disposition: _disposition(incoming: incoming, existing: existing),
      ));
    }

    // A station absent from the new revision is intentionally not cancelled.
    // The host must issue an explicit, audited amendment/cancellation command.
    final untouched = existingById.values
        .where((ticket) => !incomingIds.contains(ticket.id));
    return KitchenOrderRevisionPlan._(
      orderId: batch.orderId,
      incomingRevision: batch.orderRevision,
      decisions: decisions,
      untouchedExistingTickets: untouched,
    );
  }

  final String orderId;
  final int incomingRevision;
  final List<KitchenOrderRevisionDecision> decisions;
  final List<KitchenTicket> untouchedExistingTickets;

  bool get hasStaleRevision => decisions.any((decision) => decision.isRejected);

  bool get requiresOperatorReview =>
      decisions.any((decision) => decision.requiresOperatorReview);

  /// Equal revisions require a canonical payload comparison by the host.
  bool get requiresPayloadVerification => decisions.any((decision) =>
      decision.disposition ==
      KitchenOrderRevisionDisposition.sameRevisionReplay);

  bool get canApplyAutomatically =>
      !hasStaleRevision &&
      !requiresOperatorReview &&
      !requiresPayloadVerification;

  static KitchenOrderRevisionDisposition _disposition({
    required KitchenTicket incoming,
    required KitchenTicket? existing,
  }) {
    if (existing == null) return KitchenOrderRevisionDisposition.create;

    final persistedRevision = existing.sourceOrderRevision;
    if (persistedRevision == null) {
      return KitchenOrderRevisionDisposition.reviewLegacy;
    }
    if (incoming.sourceOrderRevision == null) {
      return KitchenOrderRevisionDisposition.reviewLegacy;
    }
    if (incoming.sourceOrderRevision! < persistedRevision) {
      return KitchenOrderRevisionDisposition.rejectStale;
    }
    if (incoming.sourceOrderRevision == persistedRevision) {
      // Payload equality is a host persistence concern; this is only a
      // candidate replay and must not be treated as proof of equal content.
      return KitchenOrderRevisionDisposition.sameRevisionReplay;
    }
    return switch (existing.stage) {
      KitchenTicketStage.queued => KitchenOrderRevisionDisposition.replaceQueued,
      KitchenTicketStage.firing ||
      KitchenTicketStage.plating ||
      KitchenTicketStage.ready => KitchenOrderRevisionDisposition.reviewInProgress,
      KitchenTicketStage.served ||
      KitchenTicketStage.cancelled => KitchenOrderRevisionDisposition.reviewClosed,
    };
  }
}
