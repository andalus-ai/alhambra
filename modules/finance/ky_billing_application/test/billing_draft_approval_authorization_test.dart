import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:test/test.dart';

void main() {
  final scope = BillingScope(
    tenantId: 'tenant-a',
    legalEntityId: 'entity-a',
    actorId: 'approver-b',
  );

  test('policy authorizer records grant with trusted submitter context', () async {
    final evaluator = _Evaluator();
    final contextReader = _ContextReader('submitter-a');
    final audit = _AuditStore();
    final authorizer = _authorizer(evaluator, contextReader, audit);

    await authorizer.authorizeDecision(
      scope: scope,
      request: _request(),
    );

    expect(contextReader.draftId, 'draft-a');
    expect(contextReader.revision, 4);
    expect(evaluator.context!.actorId, 'approver-b');
    expect(evaluator.context!.originalSubmitterId, 'submitter-a');
    expect(evaluator.context!.action, BillingDraftApprovalAction.decide);
    expect(audit.records, hasLength(1));
    expect(audit.records.single.allowed, isTrue);
    expect(audit.records.single.eventId, 'decision-event-1');
    expect(audit.records.single.policyVersion, '2026-12');
    expect(audit.records.single.tenantId, 'tenant-a');
    expect(audit.records.single.legalEntityId, 'entity-a');
  });

  test('policy denial is durably recorded before throwing', () async {
    final evaluator = _Evaluator(allowed: false);
    final audit = _AuditStore();
    final authorizer = _authorizer(
      evaluator,
      _ContextReader('submitter-a'),
      audit,
    );

    await expectLater(
      authorizer.authorizeDecision(scope: scope, request: _request()),
      throwsA(
        isA<BillingDraftApprovalAuthorizationDenied>().having(
          (error) => error.code,
          'code',
          'separation_of_duties',
        ),
      ),
    );
    expect(audit.records, hasLength(1));
    expect(audit.records.single.allowed, isFalse);
    expect(audit.records.single.denialCode, 'separation_of_duties');
  });

  test('audit failure prevents authorization from succeeding', () async {
    final audit = _AuditStore()..fail = true;
    final authorizer = _authorizer(
      _Evaluator(),
      _ContextReader(null),
      audit,
    );

    await expectLater(
      authorizer.authorizeSubmit(
        scope: scope,
        request: _request(
          expected: BillingDraftApprovalStatus.draft,
          target: BillingDraftApprovalStatus.submitted,
        ),
      ),
      throwsStateError,
    );
    expect(audit.attempts, 1);
  });

  test('action and requested transition must agree', () async {
    final audit = _AuditStore();
    final authorizer = _authorizer(
      _Evaluator(),
      _ContextReader('submitter-a'),
      audit,
    );
    await expectLater(
      authorizer.authorizeSubmit(scope: scope, request: _request()),
      throwsArgumentError,
    );
    expect(audit.attempts, 0);
  });

  test('policy decision requires stable policy and evidence identifiers', () {
    expect(
      () => BillingDraftApprovalPolicyDecision(
        allowed: true,
        evidenceId: ' ',
        policyCode: 'approval',
        policyVersion: 'v1',
        evaluatedAt: DateTime.utc(2026),
      ),
      throwsArgumentError,
    );
  });
}

BillingDraftApprovalRequest _request({
  BillingDraftApprovalStatus expected = BillingDraftApprovalStatus.submitted,
  BillingDraftApprovalStatus target = BillingDraftApprovalStatus.approved,
}) => BillingDraftApprovalRequest(
  draftId: 'draft-a',
  draftRevision: 4,
  expectedStatus: expected,
  targetStatus: target,
  eventId: 'decision-event-1',
);

BillingPolicyDraftApprovalAuthorizer _authorizer(
  _Evaluator evaluator,
  _ContextReader contextReader,
  _AuditStore audit,
) => BillingPolicyDraftApprovalAuthorizer(
  evaluator: evaluator,
  contextReader: contextReader,
  auditStore: audit,
);

final class _Evaluator implements BillingDraftApprovalPolicyEvaluator {
  _Evaluator({this.allowed = true});

  final bool allowed;
  BillingDraftApprovalPolicyContext? context;

  @override
  Future<BillingDraftApprovalPolicyDecision> evaluate({
    required BillingDraftApprovalPolicyContext context,
  }) async {
    this.context = context;
    return BillingDraftApprovalPolicyDecision(
      allowed: allowed,
      evidenceId: 'evidence-1',
      policyCode: 'billing.approval',
      policyVersion: '2026-12',
      evaluatedAt: DateTime.utc(2026, 12, 31),
      denialCode: allowed ? null : 'separation_of_duties',
    );
  }
}

final class _ContextReader
    implements BillingDraftApprovalPolicyContextReader {
  _ContextReader(this.submitter);

  final String? submitter;
  String? draftId;
  int? revision;

  @override
  Future<String?> readOriginalSubmitterId({
    required BillingScope scope,
    required String draftId,
    required int draftRevision,
  }) async {
    this.draftId = draftId;
    revision = draftRevision;
    return submitter;
  }
}

final class _AuditStore
    implements BillingDraftApprovalAuthorizationAuditStore {
  final records = <BillingDraftApprovalAuthorizationEvidence>[];
  int attempts = 0;
  bool fail = false;

  @override
  Future<void> append({
    required BillingScope scope,
    required BillingDraftApprovalAuthorizationEvidence evidence,
  }) async {
    attempts++;
    if (fail) throw StateError('audit unavailable');
    records.add(evidence);
  }
}
