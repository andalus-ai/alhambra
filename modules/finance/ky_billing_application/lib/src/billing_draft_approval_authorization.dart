import 'billing_draft_approval_coordinator.dart';
import 'billing_scope.dart';

/// Operation being authorized at the host policy boundary.
enum BillingDraftApprovalAction { submit, decide, withdraw }

/// Minimum trusted context required by policy evaluation. The original
/// submitter is loaded from persisted approval history, never from a request.
final class BillingDraftApprovalPolicyContext {
  const BillingDraftApprovalPolicyContext({
    required this.scope,
    required this.action,
    required this.request,
    required this.actorId,
    required this.originalSubmitterId,
  });

  final BillingScope scope;
  final BillingDraftApprovalAction action;
  final BillingDraftApprovalRequest request;
  final String actorId;
  final String? originalSubmitterId;
}

/// Host policy result. Policy identifiers and evidence IDs are durable
/// integration identifiers, not display labels.
final class BillingDraftApprovalPolicyDecision {
  BillingDraftApprovalPolicyDecision({
    required this.allowed,
    required this.evidenceId,
    required this.policyCode,
    required this.policyVersion,
    required this.evaluatedAt,
    this.denialCode,
  }) {
    if (evidenceId.trim().isEmpty ||
        policyCode.trim().isEmpty ||
        policyVersion.trim().isEmpty) {
      throw ArgumentError('Authorization evidence and policy identifiers are required.');
    }
    if (allowed && denialCode != null) {
      throw ArgumentError('An allowed decision cannot include a denial code.');
    }
    if (!allowed && (denialCode == null || denialCode!.trim().isEmpty)) {
      throw ArgumentError('A denied decision requires a denial code.');
    }
  }

  final bool allowed;
  final String evidenceId;
  final String policyCode;
  final String policyVersion;
  final DateTime evaluatedAt;
  final String? denialCode;
}

/// Host-owned policy engine. It evaluates role/permission, tenant and legal
/// entity membership, separation of duties, delegation and any domain policy.
abstract interface class BillingDraftApprovalPolicyEvaluator {
  Future<BillingDraftApprovalPolicyDecision> evaluate({
    required BillingDraftApprovalPolicyContext context,
  });
}

/// Reads persisted context for separation-of-duties checks. Implementations
/// must scope by tenant, legal entity, draft ID and exact revision.
abstract interface class BillingDraftApprovalPolicyContextReader {
  Future<String?> readOriginalSubmitterId({
    required BillingScope scope,
    required String draftId,
    required int draftRevision,
  });
}

/// Immutable audit evidence for a policy evaluation. Both grants and denials
/// are recorded and correlated to the requested transition event ID.
final class BillingDraftApprovalAuthorizationEvidence {
  const BillingDraftApprovalAuthorizationEvidence({
    required this.evidenceId,
    required this.eventId,
    required this.draftId,
    required this.draftRevision,
    required this.tenantId,
    required this.legalEntityId,
    required this.actorId,
    required this.action,
    required this.allowed,
    required this.policyCode,
    required this.policyVersion,
    required this.evaluatedAt,
    this.denialCode,
  });

  final String evidenceId;
  final String eventId;
  final String draftId;
  final int draftRevision;
  final String tenantId;
  final String legalEntityId;
  final String actorId;
  final BillingDraftApprovalAction action;
  final bool allowed;
  final String policyCode;
  final String policyVersion;
  final DateTime evaluatedAt;
  final String? denialCode;
}

/// Append-only host adapter. Replaying an identical evidence ID must be
/// idempotent; reusing it with different content must fail closed.
abstract interface class BillingDraftApprovalAuthorizationAuditStore {
  Future<void> append({
    required BillingScope scope,
    required BillingDraftApprovalAuthorizationEvidence evidence,
  });
}

final class BillingDraftApprovalAuthorizationDenied implements Exception {
  const BillingDraftApprovalAuthorizationDenied(this.code);
  final String code;

  @override
  String toString() => 'BillingDraftApprovalAuthorizationDenied($code)';
}

/// Bridges the M21 authorizer port to a host policy engine and durable audit.
/// Evidence is appended before the transition store is invoked; the event ID
/// is the correlation key. Hosts needing a single atomic unit across their
/// policy/audit and billing database must provide an outbox-backed adapter.
final class BillingPolicyDraftApprovalAuthorizer
    implements BillingDraftApprovalAuthorizer {
  const BillingPolicyDraftApprovalAuthorizer({
    required BillingDraftApprovalPolicyEvaluator evaluator,
    required BillingDraftApprovalPolicyContextReader contextReader,
    required BillingDraftApprovalAuthorizationAuditStore auditStore,
  }) : _evaluator = evaluator,
       _contextReader = contextReader,
       _auditStore = auditStore;

  final BillingDraftApprovalPolicyEvaluator _evaluator;
  final BillingDraftApprovalPolicyContextReader _contextReader;
  final BillingDraftApprovalAuthorizationAuditStore _auditStore;

  @override
  Future<void> authorizeSubmit({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) => _authorize(BillingDraftApprovalAction.submit, scope, request);

  @override
  Future<void> authorizeDecision({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) => _authorize(BillingDraftApprovalAction.decide, scope, request);

  @override
  Future<void> authorizeWithdraw({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) => _authorize(BillingDraftApprovalAction.withdraw, scope, request);

  Future<void> _authorize(
    BillingDraftApprovalAction action,
    BillingScope scope,
    BillingDraftApprovalRequest request,
  ) async {
    final validAction = switch (action) {
      BillingDraftApprovalAction.submit =>
        request.expectedStatus == BillingDraftApprovalStatus.draft &&
            request.targetStatus == BillingDraftApprovalStatus.submitted,
      BillingDraftApprovalAction.decide =>
        request.expectedStatus == BillingDraftApprovalStatus.submitted &&
            (request.targetStatus == BillingDraftApprovalStatus.approved ||
                request.targetStatus == BillingDraftApprovalStatus.rejected),
      BillingDraftApprovalAction.withdraw =>
        request.expectedStatus == BillingDraftApprovalStatus.submitted &&
            request.targetStatus == BillingDraftApprovalStatus.withdrawn,
    };
    if (!validAction) {
      throw ArgumentError('Approval request does not match authorization action.');
    }
    final originalSubmitterId = await _contextReader.readOriginalSubmitterId(
      scope: scope,
      draftId: request.draftId,
      draftRevision: request.draftRevision,
    );
    final context = BillingDraftApprovalPolicyContext(
      scope: scope,
      action: action,
      request: request,
      actorId: scope.actorId,
      originalSubmitterId: originalSubmitterId,
    );
    final decision = await _evaluator.evaluate(context: context);
    final evidence = BillingDraftApprovalAuthorizationEvidence(
      evidenceId: decision.evidenceId,
      eventId: request.eventId,
      draftId: request.draftId,
      draftRevision: request.draftRevision,
      tenantId: scope.tenantId,
      legalEntityId: scope.legalEntityId,
      actorId: scope.actorId,
      action: action,
      allowed: decision.allowed,
      policyCode: decision.policyCode,
      policyVersion: decision.policyVersion,
      evaluatedAt: decision.evaluatedAt.toUtc(),
      denialCode: decision.denialCode,
    );
    // Fail closed: never proceed to a state transition if evidence cannot be
    // durably recorded by the host.
    await _auditStore.append(scope: scope, evidence: evidence);
    if (!decision.allowed) {
      throw BillingDraftApprovalAuthorizationDenied(decision.denialCode!);
    }
  }
}
