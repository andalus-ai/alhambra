import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:ky_billing_application/ky_billing_application.dart';
import 'package:ky_billing_domain/ky_billing_domain.dart';
import 'package:ky_billing_sqlite/ky_billing_sqlite.dart';
import 'package:ky_money/ky_money.dart';
import 'package:test/test.dart';

void main() {
  group('BillingInvoiceDraftCoordinator + SQLite store', () {
    late Sqlite3Database database;
    late _Authorizer authorizer;
    late _Reader reader;
    late _Verifier verifier;
    late BillingInvoiceDraftCoordinator coordinator;

    setUp(() async {
      database = Sqlite3Database.memory();
      await database.open();
      await const BillingSqliteMigrator().migrate(database);
      authorizer = _Authorizer();
      reader = _Reader(_source());
      verifier = _Verifier();
      coordinator = _coordinator();
    });

    tearDown(() async => database.close());

    test('creates a scoped draft from the exact immutable source revision', () async {
      final receipt = await coordinator.createFromSource(
        scope: _scope(),
        request: _request(),
      );

      expect(receipt.replayed, isFalse);
      expect(receipt.revision, 1);
      expect(receipt.snapshot.draftId, 'draft-1');
      expect(receipt.snapshot.source.sourceRevision, 'rev-7');
      expect(receipt.snapshot.source.totals.total, _money('99'));
      expect(receipt.snapshot.tenantId, 'tenant-a');
      expect(receipt.snapshot.legalEntityId, 'entity-a');
      expect(await _count('billing_drafts'), 1);
      expect(verifier.calls, 1);
    });

    test('identical retry returns the original draft without a second row', () async {
      final first = await coordinator.createFromSource(
        scope: _scope(),
        request: _request(),
      );
      final second = await coordinator.createFromSource(
        scope: _scope(),
        request: _request(),
      );

      expect(second.replayed, isTrue);
      expect(second.revision, first.revision);
      expect(second.snapshot.toJson(), first.snapshot.toJson());
      expect(await _count('billing_drafts'), 1);
    });

    test('reusing a draft ID with changed terms conflicts', () async {
      await coordinator.createFromSource(
        scope: _scope(),
        request: _request(),
      );

      await expectLater(
        coordinator.createFromSource(
          scope: _scope(),
          request: _request(roundingPolicyCode: 'changed-policy'),
        ),
        throwsA(
          isA<BillingInvoiceDraftConflict>().having(
            (error) => error.code,
            'code',
            'draft_content_mismatch',
          ),
        ),
      );
      expect(await _count('billing_drafts'), 1);
    });

    test('source scope mismatch fails before persistence', () async {
      reader.snapshot = _source(tenant: 'tenant-other');

      await expectLater(
        coordinator.createFromSource(scope: _scope(), request: _request()),
        throwsA(
          isA<BillingInvoiceDraftConflict>().having(
            (error) => error.code,
            'code',
            'source_scope_mismatch',
          ),
        ),
      );
      expect(await _count('billing_drafts'), 0);
    });

    test('source revision mismatch fails before persistence', () async {
      reader.snapshot = _source(revision: 'rev-8');

      await expectLater(
        coordinator.createFromSource(scope: _scope(), request: _request()),
        throwsA(
          isA<BillingInvoiceDraftConflict>().having(
            (error) => error.code,
            'code',
            'source_revision_mismatch',
          ),
        ),
      );
      expect(await _count('billing_drafts'), 0);
    });

    test('authorization and fingerprint verification fail closed', () async {
      authorizer.deny = true;
      await expectLater(
        coordinator.createFromSource(scope: _scope(), request: _request()),
        throwsA(isA<StateError>()),
      );
      expect(reader.calls, 0);
      expect(await _count('billing_drafts'), 0);

      authorizer.deny = false;
      verifier.deny = true;
      await expectLater(
        coordinator.createFromSource(scope: _scope(), request: _request()),
        throwsA(isA<StateError>()),
      );
      expect(await _count('billing_drafts'), 0);
    });


    test('revises draft with optimistic concurrency and immutable source evidence', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final revisionCoordinator = BillingInvoiceDraftRevisionCoordinator(
        authorizer: authorizer,
        draftReader: BillingSqliteInvoiceDraftStore(database: database),
        revisionStore: BillingSqliteInvoiceDraftStore(database: database),
        clock: () => DateTime.utc(2026, 12, 31, 2),
      );
      final revised = await revisionCoordinator.revise(
        scope: _scope(),
        request: BillingInvoiceDraftRevisionRequest(
          draftId: 'draft-1',
          expectedRevision: 1,
          roundingPolicyCode: 'rounding-v2',
          localeCode: 'id-ID',
          paymentTerms: 'NET-30',
          dueAt: DateTime.utc(2027, 1, 30),
        ),
      );
      expect(revised.revision, 2);
      expect(revised.snapshot.source.sourceRevision, 'rev-7');
      expect(revised.snapshot.roundingPolicyCode, 'rounding-v2');
      expect(await _count('billing_draft_revisions'), 2);
    });

    test('stale draft revision fails without changing head or history', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final store = BillingSqliteInvoiceDraftStore(database: database);
      final revisionCoordinator = BillingInvoiceDraftRevisionCoordinator(
        authorizer: authorizer,
        draftReader: store,
        revisionStore: store,
        clock: () => DateTime.utc(2026, 12, 31, 2),
      );
      await revisionCoordinator.revise(
        scope: _scope(),
        request: BillingInvoiceDraftRevisionRequest(
          draftId: 'draft-1',
          expectedRevision: 1,
          roundingPolicyCode: 'rounding-v2',
        ),
      );
      await expectLater(
        revisionCoordinator.revise(
          scope: _scope(),
          request: BillingInvoiceDraftRevisionRequest(
            draftId: 'draft-1',
            expectedRevision: 1,
            roundingPolicyCode: 'rounding-v3',
          ),
        ),
        throwsA(isA<BillingInvoiceDraftRevisionConflict>()),
      );
      final head = await store.readCurrent(scope: _scope(), draftId: 'draft-1');
      expect(head.revision, 2);
      expect(await _count('billing_draft_revisions'), 2);
    });

    test('approval transition persists immutable event and idempotently replays', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final store = BillingSqliteDraftApprovalStore(database: database);
      final request = BillingDraftApprovalRequest(
        draftId: 'draft-1',
        draftRevision: 1,
        expectedStatus: BillingDraftApprovalStatus.draft,
        targetStatus: BillingDraftApprovalStatus.submitted,
        eventId: 'approval-event-1',
        reason: 'Ready for review',
      );
      final at = DateTime.utc(2026, 12, 31, 3);
      final first = await store.transition(
        scope: _scope(),
        request: request,
        actorId: 'submitter-1',
        occurredAt: at,
      );
      final replay = await store.transition(
        scope: _scope(),
        request: request,
        actorId: 'submitter-1',
        occurredAt: at.add(const Duration(minutes: 5)),
      );
      expect(first.status, BillingDraftApprovalStatus.submitted);
      expect(first.replayed, isFalse);
      expect(first.events, hasLength(1));
      expect(first.events.single.reason, 'Ready for review');
      expect(replay.replayed, isTrue);
      expect(replay.events, hasLength(1));
      expect(await _count('billing_draft_approval_events'), 1);
    });

    test('retry replays original outcome after a later approval decision', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final store = BillingSqliteDraftApprovalStore(database: database);
      final submitted = BillingDraftApprovalRequest(
        draftId: 'draft-1',
        draftRevision: 1,
        expectedStatus: BillingDraftApprovalStatus.draft,
        targetStatus: BillingDraftApprovalStatus.submitted,
        eventId: 'approval-submit',
      );
      final at = DateTime.utc(2026, 12, 31, 3);
      await store.transition(
        scope: _scope(), request: submitted, actorId: 'actor-a', occurredAt: at,
      );
      await store.transition(
        scope: BillingScope(
          tenantId: 'tenant-a',
          legalEntityId: 'entity-a',
          actorId: 'approver-a',
        ),
        request: BillingDraftApprovalRequest(
          draftId: 'draft-1',
          draftRevision: 1,
          expectedStatus: BillingDraftApprovalStatus.submitted,
          targetStatus: BillingDraftApprovalStatus.approved,
          eventId: 'approval-decision',
        ),
        actorId: 'approver-a',
        occurredAt: at.add(const Duration(minutes: 1)),
      );
      final replay = await store.transition(
        scope: _scope(),
        request: submitted,
        actorId: 'actor-a',
        occurredAt: at.add(const Duration(minutes: 5)),
      );
      expect(replay.status, BillingDraftApprovalStatus.submitted);
      expect(replay.replayed, isTrue);
      expect(replay.events, hasLength(2));
      expect(await _count('billing_draft_approval_events'), 2);
    });

    test('event ID reuse with changed content conflicts', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final store = BillingSqliteDraftApprovalStore(database: database);
      final at = DateTime.utc(2026, 12, 31, 3);
      final request = BillingDraftApprovalRequest(
        draftId: 'draft-1',
        draftRevision: 1,
        expectedStatus: BillingDraftApprovalStatus.draft,
        targetStatus: BillingDraftApprovalStatus.submitted,
        eventId: 'approval-event-1',
      );
      await store.transition(
        scope: _scope(), request: request, actorId: 'actor-a', occurredAt: at,
      );
      await expectLater(
        store.transition(
          scope: _scope(),
          request: BillingDraftApprovalRequest(
            draftId: 'draft-1',
            draftRevision: 1,
            expectedStatus: BillingDraftApprovalStatus.draft,
            targetStatus: BillingDraftApprovalStatus.submitted,
            eventId: 'approval-event-1',
            reason: 'changed',
          ),
          actorId: 'actor-a',
          occurredAt: at,
        ),
        throwsA(isA<BillingDraftApprovalConflict>()),
      );
      expect(await _count('billing_draft_approval_events'), 1);
    });

    test('stale state and draft revision are rejected without appending events', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final store = BillingSqliteDraftApprovalStore(database: database);
      final at = DateTime.utc(2026, 12, 31, 3);
      final submitted = BillingDraftApprovalRequest(
        draftId: 'draft-1',
        draftRevision: 1,
        expectedStatus: BillingDraftApprovalStatus.draft,
        targetStatus: BillingDraftApprovalStatus.submitted,
        eventId: 'approval-event-1',
      );
      await store.transition(
        scope: _scope(), request: submitted, actorId: 'actor-a', occurredAt: at,
      );
      await expectLater(
        store.transition(
          scope: _scope(),
          request: BillingDraftApprovalRequest(
            draftId: 'draft-1',
            draftRevision: 1,
            expectedStatus: BillingDraftApprovalStatus.draft,
            targetStatus: BillingDraftApprovalStatus.submitted,
            eventId: 'approval-event-2',
          ),
          actorId: 'actor-a',
          occurredAt: at.add(const Duration(seconds: 1)),
        ),
        throwsA(isA<BillingDraftApprovalConflict>()),
      );
      expect(await _count('billing_draft_approval_events'), 1);
    });

    test('new draft revision resets approval head but preserves old events', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final approvalStore = BillingSqliteDraftApprovalStore(database: database);
      await approvalStore.transition(
        scope: _scope(),
        request: BillingDraftApprovalRequest(
          draftId: 'draft-1',
          draftRevision: 1,
          expectedStatus: BillingDraftApprovalStatus.draft,
          targetStatus: BillingDraftApprovalStatus.submitted,
          eventId: 'approval-event-1',
        ),
        actorId: 'actor-a',
        occurredAt: DateTime.utc(2026, 12, 31, 3),
      );
      final revisionStore = BillingSqliteInvoiceDraftStore(database: database);
      await revisionStore.revise(
        scope: _scope(),
        draftId: 'draft-1',
        expectedRevision: 1,
        replacement: BillingInvoiceDraftSnapshot(
          draftId: 'draft-1',
          tenantId: 'tenant-a',
          legalEntityId: 'entity-a',
          source: _source(),
          roundingPolicyCode: 'rounding-v2',
        ),
        revisedAt: DateTime.utc(2026, 12, 31, 4),
      );
      final state = await database.query(
        "SELECT draft_revision, status FROM billing_draft_approval_state WHERE draft_id = 'draft-1'",
      );
      expect(state.single['draft_revision'], 2);
      expect(state.single['status'], 'draft');
      expect(await _count('billing_draft_approval_events'), 1);
    });

    test('failed approval state update rolls back appended event', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      await database.transaction((tx) async {
        await tx.execute('''
          CREATE TRIGGER test_reject_approval_state_update
          BEFORE UPDATE ON billing_draft_approval_state
          BEGIN
            SELECT RAISE(ABORT, 'forced approval state failure');
          END
        ''');
      });
      final store = BillingSqliteDraftApprovalStore(database: database);
      await expectLater(
        store.transition(
          scope: _scope(),
          request: BillingDraftApprovalRequest(
            draftId: 'draft-1',
            draftRevision: 1,
            expectedStatus: BillingDraftApprovalStatus.draft,
            targetStatus: BillingDraftApprovalStatus.submitted,
            eventId: 'approval-event-rollback',
          ),
          actorId: 'actor-a',
          occurredAt: DateTime.utc(2026, 12, 31, 3),
        ),
        throwsA(isA<Object>()),
      );
      expect(await _count('billing_draft_approval_events'), 0);
      final state = await database.query(
        "SELECT status FROM billing_draft_approval_state WHERE draft_id = 'draft-1'",
      );
      expect(state.single['status'], 'draft');
    });

    test('v3 migration backfills existing draft approval state', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      await database.transaction((tx) async {
        await tx.execute('DROP TABLE billing_draft_approval_events');
        await tx.execute('DROP TABLE billing_draft_approval_state');
        await tx.execute(
          'UPDATE billing_schema SET version = 3 WHERE singleton = 1',
        );
      });
      await const BillingSqliteMigrator().migrate(database);
      final marker = await database.query(
        'SELECT version FROM billing_schema WHERE singleton = 1',
      );
      final state = await database.query(
        "SELECT draft_revision, status FROM billing_draft_approval_state WHERE draft_id = 'draft-1'",
      );
      expect(marker.single['version'], 4);
      expect(state.single['draft_revision'], 1);
      expect(state.single['status'], 'draft');
    });

    BillingInvoiceDraftCoordinator _coordinator() =>
        BillingInvoiceDraftCoordinator(
          authorizer: authorizer,
          sourceReader: reader,
          fingerprintVerifier: verifier,
          draftStore: BillingSqliteInvoiceDraftStore(database: database),
          clock: () => DateTime.utc(2026, 12, 31, 1),
        );

    Future<int> _count(String table) async {
      final rows = await database.query('SELECT COUNT(*) AS total FROM $table');
      return rows.single['total'] as int;
    }

    test('approval reader returns scoped current state, history and pending inbox', () async {
      await coordinator.createFromSource(scope: _scope(), request: _request());
      final writer = BillingSqliteDraftApprovalStore(database: database);
      final at = DateTime.utc(2026, 12, 31, 3);
      await writer.transition(
        scope: _scope(),
        request: BillingDraftApprovalRequest(
          draftId: 'draft-1',
          draftRevision: 1,
          expectedStatus: BillingDraftApprovalStatus.draft,
          targetStatus: BillingDraftApprovalStatus.submitted,
          eventId: 'approval-read-event',
          reason: 'Ready',
        ),
        actorId: 'actor-a',
        occurredAt: at,
      );

      final reader = BillingSqliteDraftApprovalReader(database: database);
      final view = await reader.readApproval(
        scope: _scope(),
        draftId: 'draft-1',
      );
      expect(view.status, BillingDraftApprovalStatus.submitted);
      expect(view.draftRevision, 1);
      expect(view.events, hasLength(1));
      expect(view.events.single.eventId, 'approval-read-event');
      expect(view.events.single.reason, 'Ready');

      final page = await reader.listPending(
        scope: _scope(),
        query: BillingPendingApprovalQuery(limit: 10),
      );
      expect(page.items, hasLength(1));
      expect(page.items.single.draftId, 'draft-1');
      expect(page.items.single.draftRevision, 1);
      expect(page.items.single.submittedAt, at);

      final otherTenant = await reader.listPending(
        scope: BillingScope(
          tenantId: 'tenant-other',
          legalEntityId: 'entity-a',
          actorId: 'actor-a',
        ),
        query: BillingPendingApprovalQuery(limit: 10),
      );
      expect(otherTenant.items, isEmpty);
    });
  });
}

BillingScope _scope() => BillingScope(
  tenantId: 'tenant-a',
  legalEntityId: 'entity-a',
  actorId: 'actor-a',
);

BillingInvoiceDraftRequest _request({
  String roundingPolicyCode = 'rounding-v1',
}) => BillingInvoiceDraftRequest(
  draftId: 'draft-1',
  sourceReference: BillingBillableSourceReference(
    sourceSystem: 'commerce',
    sourceType: 'sales-order',
    sourceId: 'order-42',
    sourceRevision: 'rev-7',
  ),
  roundingPolicyCode: roundingPolicyCode,
  localeCode: 'id-ID',
  paymentTerms: 'NET-14',
  dueAt: DateTime.utc(2027, 1, 14),
);

Money _money(String value) => Money.parse(
  currency: CurrencyCode('IDR'),
  value: value,
);

BillingInvoicePartySnapshot _party(BillingInvoicePartyRole role, String id) =>
    BillingInvoicePartySnapshot(
      role: role,
      partyId: id,
      displayName: id,
      address: BillingInvoiceAddressSnapshot(
        countryCode: 'ID',
        addressLines: const ['Jl. Merdeka 1'],
      ),
    );

BillingBillableSourceSnapshot _source({
  String tenant = 'tenant-a',
  String entity = 'entity-a',
  String revision = 'rev-7',
}) {
  final amount = BillingInvoiceLineSnapshot(
    lineId: 'line-1',
    description: 'Consulting service',
    quantity: '2',
    unitCode: 'hour',
    unitPrice: _money('50'),
    subtotal: _money('100'),
    discount: _money('10'),
    tax: _money('9'),
    total: _money('99'),
  );
  return BillingBillableSourceSnapshot(
    sourceSystem: 'commerce',
    sourceType: 'sales-order',
    sourceId: 'order-42',
    sourceRevision: revision,
    tenantId: tenant,
    legalEntityId: entity,
    pricedAt: DateTime.utc(2026, 12, 30, 3),
    pricingPolicyVersion: 'commerce-pricing-v3',
    fingerprintAlgorithm: 'sha-256-canonical-json-v1',
    contentFingerprint: 'fingerprint-42',
    seller: _party(BillingInvoicePartyRole.seller, 'seller-1'),
    billTo: _party(BillingInvoicePartyRole.billTo, 'buyer-1'),
    lines: [amount],
    totals: BillingInvoiceMoneyTotals(
      subtotal: _money('100'),
      discount: _money('10'),
      tax: _money('9'),
      total: _money('99'),
    ),
    taxEvidence: [
      BillingInvoiceTaxEvidence(
        evidenceId: 'tax-1',
        jurisdictionCode: 'ID',
        taxTypeCode: 'VAT',
        taxPointDate: DateTime.utc(2026, 12, 30),
        taxableBase: _money('90'),
        taxAmount: _money('9'),
        policyVersion: 'id-tax-v3',
        rateNumerator: '1',
        rateDenominator: '10',
      ),
    ],
  );
}

class _Authorizer implements BillingInvoiceDraftAuthorizer, BillingInvoiceDraftRevisionAuthorizer {
  bool deny = false;

  @override
  Future<void> authorizeCreateDraft({
    required BillingScope scope,
    required BillingInvoiceDraftRequest request,
  }) async {
    if (deny) throw StateError('Draft permission denied.');
  }

  @override
  Future<void> authorizeRevise({
    required BillingScope scope,
    required BillingInvoiceDraftRevisionRequest request,
  }) async {
    if (deny) throw StateError('Draft revision permission denied.');
  }
}

class _Reader implements BillingBillableSourceReader {
  _Reader(this.snapshot);

  BillingBillableSourceSnapshot snapshot;
  int calls = 0;

  @override
  Future<BillingBillableSourceSnapshot> readSource({
    required BillingScope scope,
    required BillingBillableSourceReference reference,
  }) async {
    calls++;
    return snapshot;
  }
}

class _Verifier implements BillingBillableSourceFingerprintVerifier {
  bool deny = false;
  int calls = 0;

  @override
  Future<void> verify(BillingBillableSourceSnapshot source) async {
    calls++;
    if (deny) throw StateError('Source fingerprint verification failed.');
  }
}
