import 'dart:async';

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


class _SerialSignOffRepository extends _SignOffRepository {
  final firstWriteStarted = Completer<void>();
  final allowFirstWrite = Completer<void>();
  final persistedSnapshots = <Map<String, List<FinancialReportReleaseSignOffResolution>>>[];

  @override
  Future<void> persist() async {
    persistCalls++;
    persistedSnapshots.add(loadResolutions());
    if (persistCalls == 1) {
      firstWriteStarted.complete();
      await allowFirstWrite.future;
    }
  }
}

class _SerialDistributionRepository extends _DistributionRepository {
  final firstWriteStarted = Completer<void>();
  final allowFirstWrite = Completer<void>();
  final persistedSnapshots = <Map<String, List<FinancialReportReleaseDistributionResolution>>>[];

  @override
  Future<void> persist() async {
    persistCalls++;
    persistedSnapshots.add(loadResolutions());
    if (persistCalls == 1) {
      firstWriteStarted.complete();
      await allowFirstWrite.future;
    }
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

    final resolution = FinancialReportReleaseSignOffResolution(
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
        resolution: FinancialReportReleaseSignOffResolution(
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

    final resolution = FinancialReportReleaseDistributionResolution(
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
        resolution: FinancialReportReleaseDistributionResolution(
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

  test('sign-off awaited mutations serialize concurrent writes', () async {
    final repository = _SerialSignOffRepository();
    var eventId = 0;
    final notifier = FinancialReportReleaseSignOffNotifier(
      repository: repository,
      auditService: FinancialReportReleaseSignOffAuditService(
        nextId: () => 'signoff-event-${++eventId}',
      ),
    );
    addTearDown(notifier.dispose);
    final item = FinancialReportReleaseSignOffItem(requirement: requirement);
    final first = FinancialReportReleaseSignOffResolution(
      requirementId: 'approval',
      status: FinancialReportReleaseSignOffStatus.signed,
      signer: 'Finance director',
      signedAt: DateTime(2026, 12, 26),
      note: 'First save.',
    );
    final second = FinancialReportReleaseSignOffResolution(
      requirementId: 'approval',
      status: FinancialReportReleaseSignOffStatus.signed,
      signer: 'Finance director',
      signedAt: DateTime(2026, 12, 27),
      note: 'Second save.',
    );

    final firstWrite = notifier.recordResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: item,
      resolution: first,
    );
    await repository.firstWriteStarted.future;
    final secondWrite = notifier.recordResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: item,
      resolution: second,
    );
    await Future<void>.delayed(Duration.zero);
    expect(repository.persistCalls, 1);
    expect(repository.persistedSnapshots.single['FY2026']!.single.note, 'First save.');
    expect(notifier.state, isEmpty);

    repository.allowFirstWrite.complete();
    await Future.wait([firstWrite, secondWrite]);
    expect(repository.persistCalls, 2);
    expect(repository.persistedSnapshots[1]['FY2026']!.single.note, 'Second save.');
    expect(notifier.state['FY2026']!.single.note, 'Second save.');
    expect(repository.loadAuditEvents(), hasLength(2));
  });

  test('distribution awaited mutations serialize concurrent writes', () async {
    final repository = _SerialDistributionRepository();
    var eventId = 0;
    final notifier = FinancialReportReleaseDistributionNotifier(
      repository: repository,
      auditService: FinancialReportReleaseDistributionAuditService(
        nextId: () => 'distribution-event-${++eventId}',
      ),
    );
    addTearDown(notifier.dispose);
    final first = FinancialReportReleaseDistributionResolution(
      recipientId: 'board',
      status: FinancialReportReleaseDistributionStatus.sent,
      owner: 'Company secretary',
      updatedAt: DateTime(2026, 12, 26),
      note: 'First dispatch.',
    );
    final second = FinancialReportReleaseDistributionResolution(
      recipientId: 'board',
      status: FinancialReportReleaseDistributionStatus.acknowledged,
      owner: 'Company secretary',
      updatedAt: DateTime(2026, 12, 27),
      note: 'Acknowledged.',
    );

    final firstWrite = notifier.recordResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: FinancialReportReleaseDistributionItem(recipient: recipient),
      resolution: first,
    );
    await repository.firstWriteStarted.future;
    final secondWrite = notifier.recordResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: FinancialReportReleaseDistributionItem(recipient: recipient),
      resolution: second,
    );
    await Future<void>.delayed(Duration.zero);
    expect(repository.persistCalls, 1);
    expect(repository.persistedSnapshots.single['FY2026']!.single.note, 'First dispatch.');
    expect(notifier.state, isEmpty);

    repository.allowFirstWrite.complete();
    await Future.wait([firstWrite, secondWrite]);
    expect(repository.persistCalls, 2);
    expect(repository.persistedSnapshots[1]['FY2026']!.single.note, 'Acknowledged.');
    expect(notifier.state['FY2026']!.single.note, 'Acknowledged.');
    expect(repository.loadAuditEvents(), hasLength(2));
  });

  test('sign-off clear persists before publishing removal', () async {
    final repository = _SignOffRepository()..failPersistence = false;
    var eventId = 0;
    final notifier = FinancialReportReleaseSignOffNotifier(
      repository: repository,
      auditService: FinancialReportReleaseSignOffAuditService(
        nextId: () => 'signoff-event-${++eventId}',
      ),
    );
    addTearDown(notifier.dispose);
    final item = FinancialReportReleaseSignOffItem(requirement: requirement);
    final resolution = FinancialReportReleaseSignOffResolution(
      requirementId: 'approval',
      status: FinancialReportReleaseSignOffStatus.signed,
      signer: 'Finance director',
      signedAt: DateTime(2026, 12, 26),
      note: 'Approved.',
    );
    await notifier.recordResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: item,
      resolution: resolution,
    );
    await notifier.clearResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: item,
      actor: 'Finance director',
    );
    expect(notifier.state['FY2026'], isEmpty);
    expect(repository.persistCalls, 2);
    expect(repository.loadAuditEvents(), hasLength(2));
  });

  test('distribution clear persists before publishing removal', () async {
    final repository = _DistributionRepository()..failPersistence = false;
    var eventId = 0;
    final notifier = FinancialReportReleaseDistributionNotifier(
      repository: repository,
      auditService: FinancialReportReleaseDistributionAuditService(
        nextId: () => 'distribution-event-${++eventId}',
      ),
    );
    addTearDown(notifier.dispose);
    final item = FinancialReportReleaseDistributionItem(recipient: recipient);
    final resolution = FinancialReportReleaseDistributionResolution(
      recipientId: 'board',
      status: FinancialReportReleaseDistributionStatus.acknowledged,
      owner: 'Company secretary',
      updatedAt: DateTime(2026, 12, 26),
      note: 'Acknowledged.',
    );
    await notifier.recordResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: item,
      resolution: resolution,
    );
    await notifier.clearResolutionAndPersist(
      periodKey: 'FY2026',
      periodLabel: 'FY2026',
      item: item,
      actor: 'Company secretary',
    );
    expect(notifier.state['FY2026'], isEmpty);
    expect(repository.persistCalls, 2);
    expect(repository.loadAuditEvents(), hasLength(2));
  });

}
