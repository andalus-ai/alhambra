import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:test/test.dart';

void main() {
  final scope = BillingScope(
    tenantId: 'tenant-a',
    legalEntityId: 'entity-a',
    actorId: 'actor-a',
  );

  test('submit uses submit authorization and persists revision-bound event', () async {
    final authorizer = _Authorizer();
    final store = _Store();
    final coordinator = BillingDraftApprovalCoordinator(
      authorizer: authorizer,
      store: store,
      clock: () => DateTime.utc(2026, 12, 31),
    );
    final receipt = await coordinator.submit(
      scope: scope,
      request: _request(
        from: BillingDraftApprovalStatus.draft,
        to: BillingDraftApprovalStatus.submitted,
        eventId: 'event-1',
      ),
    );

    expect(authorizer.calls, ['submit']);
    expect(store.actorId, 'actor-a');
    expect(store.occurredAt, DateTime.utc(2026, 12, 31));
    expect(receipt.status, BillingDraftApprovalStatus.submitted);
    expect(receipt.draftRevision, 3);
    expect(receipt.events.single.draftRevision, 3);
  });

  test('decision and withdrawal use separate authorization methods', () async {
    final authorizer = _Authorizer();
    final coordinator = BillingDraftApprovalCoordinator(
      authorizer: authorizer,
      store: _Store(),
      clock: DateTime.now,
    );
    await coordinator.decide(
      scope: scope,
      request: _request(
        from: BillingDraftApprovalStatus.submitted,
        to: BillingDraftApprovalStatus.approved,
        eventId: 'event-2',
      ),
    );
    await coordinator.withdraw(
      scope: scope,
      request: _request(
        from: BillingDraftApprovalStatus.submitted,
        to: BillingDraftApprovalStatus.withdrawn,
        eventId: 'event-3',
      ),
    );
    expect(authorizer.calls, ['decision', 'withdraw']);
  });

  test('rejects unsupported transitions at request construction', () {
    expect(
      () => _request(
        from: BillingDraftApprovalStatus.approved,
        to: BillingDraftApprovalStatus.submitted,
        eventId: 'event-4',
      ),
      throwsArgumentError,
    );
  });

  test('fails closed when store returns a different revision or status', () async {
    final coordinator = BillingDraftApprovalCoordinator(
      authorizer: _Authorizer(),
      store: _Store(wrongRevision: true),
      clock: DateTime.now,
    );
    await expectLater(
      coordinator.submit(
        scope: scope,
        request: _request(
          from: BillingDraftApprovalStatus.draft,
          to: BillingDraftApprovalStatus.submitted,
          eventId: 'event-5',
        ),
      ),
      throwsStateError,
    );
  });
}

BillingDraftApprovalRequest _request({
  required BillingDraftApprovalStatus from,
  required BillingDraftApprovalStatus to,
  required String eventId,
}) => BillingDraftApprovalRequest(
  draftId: 'draft-a',
  draftRevision: 3,
  expectedStatus: from,
  targetStatus: to,
  eventId: eventId,
);

final class _Authorizer implements BillingDraftApprovalAuthorizer {
  final calls = <String>[];

  @override
  Future<void> authorizeSubmit({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) async => calls.add('submit');

  @override
  Future<void> authorizeDecision({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) async => calls.add('decision');

  @override
  Future<void> authorizeWithdraw({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
  }) async => calls.add('withdraw');
}

final class _Store implements BillingDraftApprovalStore {
  _Store({this.wrongRevision = false});

  final bool wrongRevision;
  String? actorId;
  DateTime? occurredAt;

  @override
  Future<BillingDraftApprovalReceipt> transition({
    required BillingScope scope,
    required BillingDraftApprovalRequest request,
    required String actorId,
    required DateTime occurredAt,
  }) async {
    this.actorId = actorId;
    this.occurredAt = occurredAt;
    final revision = wrongRevision
        ? request.draftRevision + 1
        : request.draftRevision;
    final event = BillingDraftApprovalEvent(
      eventId: request.eventId,
      draftId: request.draftId,
      draftRevision: revision,
      fromStatus: request.expectedStatus,
      toStatus: request.targetStatus,
      actorId: actorId,
      occurredAt: occurredAt,
    );
    return BillingDraftApprovalReceipt(
      status: request.targetStatus,
      draftRevision: revision,
      replayed: false,
      events: [event],
    );
  }
}
