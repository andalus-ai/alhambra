import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/models/financial_report_package_fingerprint.dart';
import 'package:ky_accounting/accounting/models/financial_report_package_integrity.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_distribution.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_signoff.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_control.dart';
import 'package:ky_accounting/accounting/repositories/financial_report_release_distribution_repository_provider.dart';
import 'package:ky_accounting/accounting/repositories/financial_report_release_signoff_repository_provider.dart';
import 'package:ky_accounting/accounting/states/fin_statement/financial_report_management_measure_reconciliation_provider.dart';
import 'package:ky_accounting/accounting/states/fin_statement/financial_report_package_integrity_provider.dart';
import 'package:ky_accounting/accounting/states/fin_statement/financial_report_release_distribution_provider.dart';
import 'package:ky_accounting/accounting/states/fin_statement/financial_report_release_signoff_provider.dart';

const _asOf = DateTime(2026, 12, 21);
const _periodKey = 'FY2026';

final _requirement = FinancialReportReleaseSignOffRequirement(
  id: 'approval',
  role: FinancialReportReleaseSignOffRole.approver,
  title: 'Release approval',
  description: 'Approve the report pack.',
  owner: 'Finance director',
  reference: 'Internal policy',
);

final _recipient = FinancialReportReleaseDistributionRecipient(
  id: 'board',
  name: 'Board',
  role: 'Governance recipient',
  organization: 'Example entity',
  channel: FinancialReportReleaseDistributionChannel.portal,
  requiresAcknowledgement: true,
  dueDate: DateTime(2027, 1, 10),
  purpose: 'Governance distribution.',
);

final _verifiedIntegrity = FinancialReportPackageIntegrity(
  status: FinancialReportPackageIntegrityStatus.verified,
  closeRecord: null,
  currentFingerprint: const FinancialReportPackageFingerprint(
    algorithm: 'sha256',
    hash: 'verified-report-package',
  ),
);

FinancialReportReleaseSignOffResolution _signedResolution() {
  return FinancialReportReleaseSignOffResolution(
    requirementId: 'approval',
    status: FinancialReportReleaseSignOffStatus.signed,
    signer: 'Finance director',
    signedAt: _asOf,
    note: 'Approved.',
  );
}

FinancialReportReleaseDistributionResolution _acknowledgedResolution() {
  return FinancialReportReleaseDistributionResolution(
    recipientId: 'board',
    status: FinancialReportReleaseDistributionStatus.acknowledged,
    owner: 'Company secretary',
    updatedAt: _asOf,
    note: 'Acknowledged.',
  );
}

ProviderContainer _createContainer({
  InMemoryFinancialReportReleaseSignOffRepository? signOffRepository,
  InMemoryFinancialReportReleaseDistributionRepository?
  distributionRepository,
}) {
  return ProviderContainer(
    overrides: [
      financialReportReleaseSignOffRepositoryProvider.overrideWith(
        (ref) =>
            signOffRepository ??
            InMemoryFinancialReportReleaseSignOffRepository(),
      ),
      financialReportReleaseDistributionRepositoryProvider.overrideWith(
        (ref) =>
            distributionRepository ??
            InMemoryFinancialReportReleaseDistributionRepository(),
      ),
      currentFinancialReportReleaseSignOffPeriodKeyProvider.overrideWith(
        (ref) => _periodKey,
      ),
      currentFinancialReportReleaseSignOffRequirementsProvider.overrideWith(
        (ref) => [_requirement],
      ),
      currentFinancialReportReleaseDistributionRecipientsProvider.overrideWith(
        (ref) => [_recipient],
      ),
      currentFinancialReportPackageIntegrityProvider.overrideWith(
        (ref) => _verifiedIntegrity,
      ),
      currentFinancialReportManagementMeasureReconciliationsProvider.overrideWith(
        (ref) => const [],
      ),
    ],
  );
}

void main() {
  test('sign-off mutation invalidates the shared release summary', () {
    final container = _createContainer();
    addTearDown(container.dispose);

    final before = container.read(
      currentFinancialReportReleaseControlSummaryProvider,
    );
    expect(before.signOffComplete, isFalse);
    expect(before.releaseComplete, isFalse);

    container
        .read(financialReportReleaseSignOffProvider.notifier)
        .upsertResolution(
          periodKey: _periodKey,
          resolution: _signedResolution(),
        );

    final afterSignOff = container.read(
      currentFinancialReportReleaseControlSummaryProvider,
    );
    expect(afterSignOff.signOffComplete, isTrue);
    expect(afterSignOff.distributionComplete, isFalse);
    expect(afterSignOff.releaseComplete, isFalse);

    container
        .read(financialReportReleaseDistributionProvider.notifier)
        .upsertResolution(
          periodKey: _periodKey,
          resolution: _acknowledgedResolution(),
        );

    final released = container.read(
      currentFinancialReportReleaseControlSummaryProvider,
    );
    expect(released.signOffComplete, isTrue);
    expect(released.distributionComplete, isTrue);
    expect(released.releaseComplete, isTrue);
  });

  test('distribution mutation and removal invalidate the shared release summary', () {
    final signOffRepository = InMemoryFinancialReportReleaseSignOffRepository(
      resolutionsByPeriod: {
        _periodKey: [_signedResolution()],
      },
    );
    final container = _createContainer(signOffRepository: signOffRepository);
    addTearDown(container.dispose);

    final before = container.read(
      currentFinancialReportReleaseControlSummaryProvider,
    );
    expect(before.signOffComplete, isTrue);
    expect(before.distributionComplete, isFalse);
    expect(before.releaseComplete, isFalse);

    final notifier = container.read(
      financialReportReleaseDistributionProvider.notifier,
    );
    notifier.upsertResolution(
      periodKey: _periodKey,
      resolution: _acknowledgedResolution(),
    );

    final afterAcknowledgement = container.read(
      currentFinancialReportReleaseControlSummaryProvider,
    );
    expect(afterAcknowledgement.distributionComplete, isTrue);
    expect(afterAcknowledgement.releaseComplete, isTrue);

    notifier.removeResolution(
      periodKey: _periodKey,
      recipientId: _recipient.id,
    );

    final afterRemoval = container.read(
      currentFinancialReportReleaseControlSummaryProvider,
    );
    expect(afterRemoval.distributionComplete, isFalse);
    expect(afterRemoval.releaseComplete, isFalse);
  });
}
