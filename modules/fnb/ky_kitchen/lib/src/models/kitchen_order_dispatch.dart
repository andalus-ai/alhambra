import 'package:ky_fnb_core/ky_fnb_core.dart';

import 'kitchen_ticket.dart';

/// A single accepted Commerce order line after host-owned menu/station routing.
///
/// The host adapter maps the canonical Commerce order line into this snapshot.
/// It must not trust customer, tenant or principal identifiers supplied by UI.
class KitchenOrderLineSnapshot {
  KitchenOrderLineSnapshot({
    required this.id,
    required this.productId,
    required this.menuItemId,
    required this.name,
    required this.quantity,
    required this.stationId,
    required this.stationName,
    Iterable<String> modifiers = const [],
    Iterable<FnbDietaryTag> dietaryTags = const [],
    this.notes,
  }) : modifiers = List.unmodifiable(modifiers),
       dietaryTags = List.unmodifiable(dietaryTags) {
    _requireStableId(id, 'id');
    _requireStableId(productId, 'productId');
    _requireStableId(menuItemId, 'menuItemId');
    _requireStableId(stationId, 'stationId');
    _requireStableId(stationName, 'stationName');
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'Must not be empty.');
    }
    if (quantity < 1) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
  }

  final String id;
  final String productId;
  final String menuItemId;
  final String name;
  final int quantity;
  final String stationId;
  final String stationName;
  final List<String> modifiers;
  final List<FnbDietaryTag> dietaryTags;
  final String? notes;
}

/// A normalized snapshot of an accepted Commerce order for kitchen dispatch.
///
/// Monetary values, payment state and customer master data are deliberately
/// absent: those remain owned by Commerce, Payment and Customer.
class AcceptedCommerceOrderSnapshot {
  AcceptedCommerceOrderSnapshot({
    required this.orderId,
    required this.revision,
    required this.customerLabel,
    required this.dueAt,
    required Iterable<KitchenOrderLineSnapshot> lines,
    this.serviceContext,
  }) : lines = List.unmodifiable(lines) {
    _requireStableId(orderId, 'orderId');
    if (revision < 0) {
      throw ArgumentError.value(revision, 'revision', 'Must not be negative.');
    }
    if (customerLabel.trim().isEmpty) {
      throw ArgumentError.value(
        customerLabel,
        'customerLabel',
        'Must not be empty.',
      );
    }
    if (this.lines.isEmpty) {
      throw ArgumentError('An accepted order must contain at least one line.');
    }
    final lineIds = <String>{};
    for (final line in this.lines) {
      if (!lineIds.add(line.id)) {
        throw ArgumentError('Order line IDs must be unique.');
      }
    }
  }

  final String orderId;
  final int revision;
  final String customerLabel;
  final DateTime dueAt;
  final List<KitchenOrderLineSnapshot> lines;
  final FnbServiceContext? serviceContext;
}

/// An immutable, station-grouped dispatch unit derived from one order revision.
class KitchenOrderDispatchBatch {
  KitchenOrderDispatchBatch._({
    required this.orderId,
    required this.orderRevision,
    required this.idempotencyKey,
    required Iterable<KitchenTicket> tickets,
  }) : tickets = List.unmodifiable(tickets);

  factory KitchenOrderDispatchBatch.fromAcceptedOrder(
    AcceptedCommerceOrderSnapshot order,
  ) {
    final byStation = <String, List<KitchenOrderLineSnapshot>>{};
    final stationNames = <String, String>{};
    for (final line in order.lines) {
      final previousName = stationNames[line.stationId];
      if (previousName != null && previousName != line.stationName) {
        throw ArgumentError(
          'Station ${line.stationId} has conflicting display names.',
        );
      }
      stationNames[line.stationId] = line.stationName;
      byStation.putIfAbsent(line.stationId, () => []).add(line);
    }

    final tickets = <KitchenTicket>[];
    for (final entry in byStation.entries) {
      final stationId = entry.key;
      final stationLines = entry.value;
      tickets.add(
        KitchenTicket(
          id:
              'kitchen:${Uri.encodeComponent(order.orderId)}:'
              '${Uri.encodeComponent(stationId)}',
          orderId: order.orderId,
          sourceOrderRevision: order.revision,
          stationId: stationId,
          stationName: stationNames[stationId]!,
          customerLabel: order.customerLabel,
          dueAt: order.dueAt,
          stage: KitchenTicketStage.queued,
          serviceContext: order.serviceContext,
          items: stationLines
              .map(
                (line) => KitchenTicketItem(
                  menuItemId: line.menuItemId,
                  name: line.name,
                  quantity: line.quantity,
                  modifiers: line.modifiers,
                  sourceOrderLineId: line.id,
                  sourceProductId: line.productId,
                  dietaryTags: line.dietaryTags,
                  notes: line.notes,
                ),
              )
              .toList(growable: false),
        ),
      );
    }

    return KitchenOrderDispatchBatch._(
      orderId: order.orderId,
      orderRevision: order.revision,
      idempotencyKey:
          'commerce-order:${Uri.encodeComponent(order.orderId)}:'
          '${order.revision}',
      tickets: tickets,
    );
  }

  final String orderId;
  final int orderRevision;

  /// Stable across retries of the same order revision.
  final String idempotencyKey;

  /// One ticket per routed kitchen station, preserving source line identities.
  final List<KitchenTicket> tickets;
}

enum KitchenOrderDispatchOutcome { accepted, duplicate, rejected }

class KitchenOrderDispatchResult {
  KitchenOrderDispatchResult({
    required this.outcome,
    Iterable<String> ticketIds = const [],
    this.message,
  }) : ticketIds = List.unmodifiable(ticketIds);

  final KitchenOrderDispatchOutcome outcome;
  final List<String> ticketIds;
  final String? message;

  bool get accepted =>
      outcome == KitchenOrderDispatchOutcome.accepted ||
      outcome == KitchenOrderDispatchOutcome.duplicate;
}

/// Host-owned persistence/dispatch boundary for accepted Commerce orders.
///
/// Implementations MUST atomically deduplicate by
/// [KitchenOrderDispatchBatch.idempotencyKey].
/// Replays with the same key and payload return
/// [KitchenOrderDispatchOutcome.duplicate]
/// and the original ticket IDs. Reuse of a key with a different payload must be
/// rejected. The host derives tenant/workspace/principal scope from trusted
/// authentication context; it must never accept scope from this DTO.
abstract interface class KitchenOrderDispatchPort {
  Future<KitchenOrderDispatchResult> dispatch(
    KitchenOrderDispatchBatch batch,
  );
}

void _requireStableId(String value, String field) {
  if (value.trim().isEmpty || value != value.trim()) {
    throw ArgumentError.value(
      value,
      field,
      'Must be a non-empty stable identifier.',
    );
  }
}
