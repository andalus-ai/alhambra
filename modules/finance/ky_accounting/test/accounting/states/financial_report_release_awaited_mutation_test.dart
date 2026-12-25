import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_distribution.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_signoff.dart';
import 'package:ky_accounting/accounting/repositories/financial_report_release_distribution_repository_provider.dart';
import 'package:ky_accounting/accounting/repositories/financial_report_release_signoff_repository_provider.dart';
import 'package:ky_accounting/accounting/services/financial_report_release_distribution_audit_service.dart';
import 'package:ky_accounting/accounting/services/financial_report_release_signoff_audit_service.dart';
import 'package:ky_accounting/accounting/states/fin_statement/financial_report_release_distribution_provider.dart';
import 'package:ky_accounting/accounting/states/fin_statement/financial_report_release_signoff_provider.dart';

class _SignOffRepository extends InMemoryFinancialReportReleaseSignOffRepository
    implements HydratableFinancialReportReleaseSignOffRepository {
  bool failHydration = false;
  bool failPersistence = true;
  int persistCalls = 0;

  @override
  Future<void> hydrate() async {
    if (failHydration) throw StateError('snapshot unavailable');
  }

  @override
  Future<void> persist() async {
    persistCalls++;
    if (failPersistence) throw StateError('write unavailable');
  }
}

class _DistributionRepository
    extends InMemoryFinancialReportReleaseDistributionRepository
    implements HydratableFinancialReportReleaseDistributionRepository {
  bool failHydration = false;
  bool failPersistence = true;
  int persistCalls = 0;

  @override
  Future<void> hydrate() async {
    if (failHydration) throw StateError('snapshot unavailable');
  }

  @override
  Future<void> persist() async {
    persistCalls++;
    if (failPersistence) throw StateError('write unavailable');
  }
}

void main() {
  final requirement = FinancialReportReleaseSignOffRequirement(
    id: 'approval',
    role: FinancialReportReleaseSignOffRole.approver,
    title: 'Release approval',
    description: 'Approve the report pack.',
    owner: 'Finance director',
    reference: 'Internal policy',
  );
  final recipient = FinancialReportReleaseDistributionRecipient(
    id: 'board',
    name: 'Board',
    role: 'Governance recipient',
    organization: 'Example entity',
    channel: FinancialReportReleaseDistributionChannel.portal,
    requiresAcknowledgement: true,
    dueDate: DateTime(2027, 1, 10),
    purpose: 'Governance distribution.',
  );

  test('sign-off mutation publishes only after persistence and can retry', () async {
    final repository = _SignOffRepository();
    final notifier = FinancialReportReleaseSignOffNotifier(
      repository: repository,
      auditService: FinancialReportReleaseSignOffAuditService(
        nextId: () => 'signoff-event-1',
      ),
    );
    addTearDown(notifier.dispose);

    const resolution = FinancialReportReleaseSignOffResolution(
      requirementId: 'approval',
      status: FinancialReportReleaseSignOffStatus.signed,
      signer: 'Finance director',
      signedAt: DateTime(2026, 12, 26),
      note: 'Approved.',
    );
    final item = FinancialReportReleaseSignOffItem(requirement: requirement);

    await expectLater(
      notifier.recordResolutionAndPersist(
        periodKey: 'FY2026',
        periodLabel: 'FY2026',
        item: item,
        resolution: resolution,
      ),
      throwsStateError,
    );
    expect(notifier.state, isEmpty);
    expect(repository.loadAuditEvents(), hasLength(1));

    await expectLater(
      notifier.ensureReady(),
      throwsStateError,
    );

    repository.failPersistence = false;
    await notifier.retryPendingPersistence();
    expect(notifier.state['FY2026'], [resolution]);
    expect(repository.persistCalls, 2);
    expect(repository.loadAuditEvents(), hasLength(1));
  });

  test('sign-off hydration failure blocks mutation', () async {
    final repository = _SignOffRepository()..failHydration = true;
    final notifier = FinancialReportReleaseSignOffNotifier(
      repository: repository,
      auditService: FinancialReportReleaseSignOffAuditService(),
    );
    addTearDown(notifier.dispose);

    await expectLater(notifier.ensureReady(), throwsStateError);
    await expectLater(
      notifier.recordResolutionAndPersist(
        periodKey: 'FY2026',
        periodLabel: 'FY2026',
        item: FinancialReportReleaseSignOffItem(requirement: requirement),
        resolution: const FinancialReportReleaseSignOffResolution(
          requirementId: 'approval',
          status: FinancialReportReleaseSignOffStatus.signed,
          signer: 'Finance director',
          signedAt: DateTime(2026, 12, 26),
          note: 'Approved.',
        ),
      ),
      throwsStateError,
    );
    expect(repository.loadResolutions(), isEmpty);
  });

  test('distribution mutation publishes only after persistence and can retry', () async {
    final repository = _DistributionRepository();
    final notifier = FinancialReportReleaseDistributionNotifier(
      repository: repository,
      auditService: FinancialReportReleaseDistributionAuditService(
        nextId: () => 'distribution-event-1',
      ),
    );
    addTearDown(notifier.dispose);

    const resolution = FinancialReportReleaseDistributionResolution(
      recipientId: 'board',
      status: FinancialReportReleaseDistributionStatus.acknowledged,
      owner: 'Company secretary',
      updatedAt: DateTime(2026, 12, 26),
      note: 'Acknowledged.',
    );

    await expectLater(
      notifier.recordResolutionAndPersist(
        periodKey: 'FY2026',
        periodLabel: 'FY2026',
        item: FinancialReportReleaseDistributionItem(recipient: recipient),
        resolution: resolution,
      ),
      throwsStateError,
    );
    expect(notifier.state, isEmpty);
    expect(repository.loadAuditEvents(), hasLength(1));

    repository.failPersistence = false;
    await notifier.retryPendingPersistence();
    expect(notifier.state['FY2026'], [resolution]);
    expect(repository.persistCalls, 2);
    expect(repository.loadAuditEvents(), hasLength(1));
  });

  test('distribution hydration failure blocks mutation', () async {
    final repository = _DistributionRepository()..failHydration = true;
    final notifier = FinancialReportReleaseDistributionNotifier(
      repository: repository,
      auditService: FinancialReportReleaseDistributionAuditService(),
    );
    addTearDown(notifier.dispose);

    await expectLater(notifier.ensureReady(), throwsStateError);
    await expectLater(
      notifier.recordResolutionAndPersist(
        periodKey: 'FY2026',
        periodLabel: 'FY2026',
        item: FinancialReportReleaseDistributionItem(recipient: recipient),
        resolution: const FinancialReportReleaseDistributionResolution(
          recipientId: 'board',
          status: FinancialReportReleaseDistributionStatus.acknowledged,
          owner: 'Company secretary',
          updatedAt: DateTime(2026, 12, 26),
          note: 'Acknowledged.',
        ),
      ),
      throwsStateError,
    );
    expect(repository.loadResolutions(), isEmpty);
  });
}
