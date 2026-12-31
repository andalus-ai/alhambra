import 'billing_scope.dart';

/// Current approval state of one exact invoice-draft revision.
enum BillingDraftApprovalStatus {
  draft,
  submitted,
  approved,
  rejected,
  withdrawn,
}

/// A durable decision or submission event. Stores must persist these
/// append-only and return them in chronological order.
final class BillingDraftApprovalEvent {
  const BillingDraftApprovalEvent({
    required this.eventId,
    required this.draftId,
    required this.draftRevision,
    required this.fromStatus,
    required this.toStatus,
    required this.actorId,
    required this.occurredAt,
    this.reason,
  });

  final String eventId;
  final String draftId;
  final int draftRevision;
  final BillingDraftApprovalStatus fromStatus;
  final BillingDraftApprovalStatus toStatus;
  final String actorId;
  final DateTime occurredAt;
  final String? reason;
}

final class BillingDraftApprovalRequest {
  BillingDraftApprovalRequest({
    required this.draftId,
    required this.draftRevision,
    required this.expectedStatus,
    required this.targetStatus,
    required this.eventId,
    this.reason,
  }) {
    if (draftId.trim().isEmpty || eventId.trim().isEmpty) {
      throw ArgumentError('draftId and eventId must not be empty.');
    }
    if (draftRevision <= 0) {
      throw ArgumentError.value(draftRevision, 'draftRevision');
    }
    if (reason != null && reason!.trim().isEmpty) {
      throw ArgumentError.value(reason, 'reason');
    }
    if (!_allowed(expectedStatus, targetStatus)) {
      throw ArgumentError('Unsupported approval transition.');
    }
  }

  final String draftId;
  final int draftRevision;
  final BillingDraftApprovalStatus expectedStatus;
  final BillingDraftApprovalStatus targetStatus;
  final String eventId;
  final String? reason;
}

/// Separate permissions prevent submitters from implicitly approving.
abstract interface class BillingDraftApprovalAuthorizer {
  Future<void> authorizeSubmit({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  });

  Future<void> authorizeDecision({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  });

  Future<void> authorizeWithdraw({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  });
}

final class BillingDraftApprovalReceipt {
  const BillingDraftApprovalReceipt({
    required this.status,
    required this.draftRevision,
    required this.replayed,
    required this.events,
  });

  final BillingDraftApprovalStatus status;
  final int draftRevision;
  final bool replayed;
  final List<BillingDraftApprovalEvent> events;
}

/// Transactional store contract. A transition must compare the expected
/// revision and status, append the event, and update the current state atomically.
abstract interface class BillingDraftApprovalStore {
  Future<BillingDraftApprovalReceipt> transition({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
    required String actorId,
    required DateTime occurredAt,
  });
}

final class BillingDraftApprovalConflict implements Exception {
  const BillingDraftApprovalConflict(this.code);
  final String code;

  @override
  String toString() => 'BillingDraftApprovalConflict($code)';
}

/// Orchestrates authorization and state transitions without issuing invoices.
final class BillingDraftApprovalCoordinator {
  const BillingDraftApprovalCoordinator({
    required BillingDraftApprovalAuthorizer authorizer,
    required BillingDraftApprovalStore store,
    required DateTime Function() clock,
  }) : _authorizer = authorizer,
       _store = store,
       _clock = clock;

  final BillingDraftApprovalAuthorizer _authorizer;
  final BillingDraftApprovalStore _store;
  final DateTime Function() _clock;

  Future<BillingDraftApprovalReceipt> submit({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) => _transition(scope, request, _authorizer.authorizeSubmit);

  Future<BillingDraftApprovalReceipt> decide({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) => _transition(scope, request, _authorizer.authorizeDecision);

  Future<BillingDraftApprovalReceipt> withdraw({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) => _transition(scope, request, _authorizer.authorizeWithdraw);

  Future<BillingDraftApprovalReceipt> _transition(
    BillingScope scope,
    BillingDraftApprovalRequest request,
    Future<void> Function({
      required BillingScope scope,
      required BillingDraftApprovalRequest request,
    }) authorize,
  ) async {
    await authorize(scope: scope, request: request);
    final result = await _store.transition(
      scope: scope,
      request: request,
      actorId: scope.actorId,
      occurredAt: _clock().toUtc(),
    );
    if (result.draftRevision != request.draftRevision ||
        result.status != request.targetStatus) {
      throw StateError('Approval store returned a mismatched transition.');
    }
    return result;
  }
}

bool _allowed(
  BillingDraftApprovalStatus from,
  BillingDraftApprovalStatus to,
) => switch ((from, to)) {
  (BillingDraftApprovalStatus.draft, BillingDraftApprovalStatus.submitted) =>
    true,
  (BillingDraftApprovalStatus.submitted, BillingDraftApprovalStatus.approved) =>
    true,
  (BillingDraftApprovalStatus.submitted, BillingDraftApprovalStatus.rejected) =>
    true,
  (BillingDraftApprovalStatus.submitted, BillingDraftApprovalStatus.withdrawn) =>
    true,
  _ => false,
};
