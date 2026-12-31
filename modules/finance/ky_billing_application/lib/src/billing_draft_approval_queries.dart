import 'billing_draft_approval_coordinator.dart';
import 'billing_scope.dart';

/// Read-only approval state and immutable history for one scoped draft.
final class BillingDraftApprovalView {
  BillingDraftApprovalView({
    required this.draftId,
    required this.draftRevision,
    required this.status,
    required this.updatedAt,
    required List<BillingDraftApprovalEvent> events,
  }) : events = List.unmodifiable(events) {
    if (draftId.trim().isEmpty || draftRevision <= 0) {
      throw ArgumentError('A valid draft identity and revision are required.');
    }
  }

  final String draftId;
  final int draftRevision;
  final BillingDraftApprovalStatus status;
  final DateTime updatedAt;
  final List<BillingDraftApprovalEvent> events;
}

/// A minimal pending-work item. It deliberately excludes invoice amounts,
/// customer data and draft payloads from the approver inbox.
final class BillingPendingDraftApproval {
  const BillingPendingDraftApproval({
    required this.draftId,
    required this.draftRevision,
    required this.submittedAt,
  });

  final String draftId;
  final int draftRevision;
  final DateTime submittedAt;
}

/// Stable keyset cursor. The pair must be copied from the last returned item.
final class BillingPendingApprovalCursor {
  const BillingPendingApprovalCursor({
    required this.submittedAt,
    required this.draftId,
  });

  final DateTime submittedAt;
  final String draftId;
}

final class BillingPendingApprovalQuery {
  BillingPendingApprovalQuery({
    this.limit = 25,
    this.cursor,
  }) {
    if (limit < 1 || limit > 100) {
      throw ArgumentError.value(limit, 'limit', 'Must be between 1 and 100.');
    }
    if (cursor != null && cursor!.draftId.trim().isEmpty) {
      throw ArgumentError.value(cursor, 'cursor');
    }
  }

  final int limit;
  final BillingPendingApprovalCursor? cursor;
}

final class BillingPendingApprovalPage {
  BillingPendingApprovalPage({
    required List<BillingPendingDraftApproval> items,
    required this.nextCursor,
  }) : items = List.unmodifiable(items);

  final List<BillingPendingDraftApproval> items;
  final BillingPendingApprovalCursor? nextCursor;
}

/// Persistence read port. Implementations must constrain every operation by
/// trusted tenant and legal-entity scope and use deterministic ordering.
abstract interface class BillingDraftApprovalReadStore {
  Future<BillingDraftApprovalView> readApproval({
    required BillingScope scope,
    required String draftId,
  });

  Future<BillingPendingApprovalPage> listPending({
    required BillingScope scope,
    required BillingPendingApprovalQuery query,
  });
}

/// Read permissions are independent of submit/decision permissions. Hosts
/// decide whether an actor may inspect one draft or an approver inbox.
abstract interface class BillingDraftApprovalReadAuthorizer {
  Future<void> authorizeReadApproval({
    required BillingScope scope,
    required String draftId,
  });

  Future<void> authorizeReadPending({
    required BillingScope scope,
    required BillingPendingApprovalQuery query,
  });
}

final class BillingDraftApprovalQueryService {
  const BillingDraftApprovalQueryService({
    required BillingDraftApprovalReadAuthorizer authorizer,
    required BillingDraftApprovalReadStore store,
  }) : _authorizer = authorizer,
       _store = store;

  final BillingDraftApprovalReadAuthorizer _authorizer;
  final BillingDraftApprovalReadStore _store;

  Future<BillingDraftApprovalView> readApproval({
    required BillingScope scope,
    required String draftId,
  }) async {
    if (draftId.trim().isEmpty) {
      throw ArgumentError.value(draftId, 'draftId');
    }
    await _authorizer.authorizeReadApproval(
      scope: scope,
      draftId: draftId,
    );
    final view = await _store.readApproval(scope: scope, draftId: draftId);
    if (view.draftId != draftId) {
      throw StateError('Approval read store returned a mismatched draft.');
    }
    return view;
  }

  Future<BillingPendingApprovalPage> listPending({
    required BillingScope scope,
    BillingPendingApprovalQuery query = const BillingPendingApprovalQuery(),
  }) async {
    await _authorizer.authorizeReadPending(scope: scope, query: query);
    final page = await _store.listPending(scope: scope, query: query);
    if (page.items.length > query.limit) {
      throw StateError('Approval read store exceeded the requested page size.');
    }
    return page;
  }
}
