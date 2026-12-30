import 'kitchen_ticket.dart';
import 'kitchen_ticket_action.dart';
import 'kitchen_operator_context.dart';

/// A host-authorized, optimistic-concurrency command for one kitchen ticket.
class KitchenTicketTransitionCommand {
  const KitchenTicketTransitionCommand({
    required this.commandId,
    required this.ticketId,
    required this.action,
    required this.expectedStage,
    required this.expectedStateVersion,
    required this.operator,
    required this.occurredAt,
  });

  /// Stable idempotency key generated once per operator intent.
  final String commandId;
  final String ticketId;
  final KitchenTicketAction action;
  final KitchenTicketStage expectedStage;
  final int expectedStateVersion;
  final KitchenOperatorContext operator;
  final DateTime occurredAt;
}

enum KitchenTicketTransitionOutcome {
  applied,
  duplicate,
  idempotencyConflict,
  ticketNotFound,
  staleState,
  unavailable,
}

/// Operator-facing interpretation of a durable transition response.
/// This is presentation guidance only; the durable adapter remains the
/// authority for whether a command committed.
enum KitchenTicketTransitionFeedbackKind {
  applied,
  duplicate,
  conflict,
  missing,
  stale,
  unavailable,
  uncertain,
  reconciliationFailed,
}

class KitchenTicketTransitionFeedback {
  const KitchenTicketTransitionFeedback({
    required this.kind,
    required this.message,
  });

  final KitchenTicketTransitionFeedbackKind kind;
  final String message;

  bool get isUncertain =>
      kind == KitchenTicketTransitionFeedbackKind.unavailable ||
      kind == KitchenTicketTransitionFeedbackKind.uncertain;
}

/// Result returned by the durable transition boundary.
class KitchenTicketTransitionResult {
  const KitchenTicketTransitionResult({
    required this.outcome,
    required this.commandId,
    required this.ticketId,
    this.ticket,
  });

  final KitchenTicketTransitionOutcome outcome;
  final String commandId;
  final String ticketId;
  final KitchenTicket? ticket;

  bool get applied => outcome == KitchenTicketTransitionOutcome.applied;
}

/// Durable audit row. Actor identity is supplied by the trusted host, never
/// inferred from a display label or an untrusted widget payload.
class KitchenTicketActionAuditRecord {
  const KitchenTicketActionAuditRecord({
    required this.commandId,
    required this.ticketId,
    required this.orderId,
    required this.action,
    required this.fromStage,
    required this.toStage,
    required this.stateVersion,
    required this.operator,
    required this.occurredAt,
  });

  final String commandId;
  final String ticketId;
  final String orderId;
  final KitchenTicketAction action;
  final KitchenTicketStage fromStage;
  final KitchenTicketStage toStage;
  final int stateVersion;
  final KitchenOperatorContext operator;
  final DateTime occurredAt;
}

/// Persistence port for authorized, durable kitchen ticket operations.
abstract interface class KitchenTicketTransitionPort {
  Future<KitchenTicketTransitionResult> transitionTicket({
    required String trustedScopeId,
    required KitchenTicketTransitionCommand command,
  });

  Future<List<KitchenTicketActionAuditRecord>> listTicketActionHistory({
    required String trustedScopeId,
    required String ticketId,
  });
}
