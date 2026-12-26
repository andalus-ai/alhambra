import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/models/financial_report_package_fingerprint.dart';
import 'package:ky_accounting/accounting/models/financial_report_package_integrity.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_distribution.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_signoff.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_control.dart';
import 'package:ky_accounting/accounting/services/financial_report_release_control_service.dart';

const _asOf = DateTime(2026, 12, 21);

FinancialReportPackageIntegrity _integrity({
  FinancialReportPackageIntegrityStatus status =
      FinancialReportPackageIntegrityStatus.verified,
}) {
  return FinancialReportPackageIntegrity(
    status: status,
    closeRecord: null,
    currentFingerprint: const FinancialReportPackageFingerprint(
      algorithm: 'sha256',
      hash: 'report-package-fingerprint',
    ),
  );
}

FinancialReportReleaseSignOffItem _signOff({
  bool signed = true,
  bool requiredBeforeRelease = true,
}) {
  return FinancialReportReleaseSignOffItem(
    requirement: FinancialReportReleaseSignOffRequirement(
      id: 'approval',
      role: FinancialReportReleaseSignOffRole.approver,
      title: 'Approved for release',
      description: 'Approve the report pack.',
      owner: 'Finance director',
      reference: 'Internal policy',
      requiredBeforeRelease: requiredBeforeRelease,
    ),
    resolution: signed
        ? const FinancialReportReleaseSignOffResolution(
            requirementId: 'approval',
            status: FinancialReportReleaseSignOffStatus.signed,
            signer: 'Finance director',
            signedAt: _asOf,
            note: 'Approved.',
          )
        : null,
  );
}

FinancialReportReleaseDistributionItem _distribution({
  FinancialReportReleaseDistributionStatus status =
      FinancialReportReleaseDistributionStatus.acknowledged,
  bool requiresAcknowledgement = true,
}) {
  return FinancialReportReleaseDistributionItem(
    recipient: FinancialReportReleaseDistributionRecipient(
      id: 'board',
      name: 'Board',
      role: 'Governance recipient',
      organization: 'Example entity',
      channel: FinancialReportReleaseDistributionChannel.portal,
      requiresAcknowledgement: requiresAcknowledgement,
      dueDate: DateTime(2027, 1, 10),
      purpose: 'Governance distribution.',
    ),
    resolution: FinancialReportReleaseDistributionResolution(
      recipientId: 'board',
      status: status,
      owner: 'Company secretary',
      updatedAt: _asOf,
      note: 'Distribution update.',
    ),
  );
}

void main() {
  const service = FinancialReportReleaseControlService();

  test('sign-off remains a release blocker even when distribution is complete', () {
    final summary = service.summarize(
      signOffItems: [_signOff(signed: false)],
      distributionItems: [_distribution()],
      packageIntegrity: _integrity(),
      asOf: _asOf,
    );

    expect(summary.packageVerified, isTrue);
    expect(summary.signOffComplete, isFalse);
    expect(summary.distributionComplete, isTrue);
    expect(summary.releaseComplete, isFalse);
    expect(
      summary.stages
          .singleWhere((stage) =>
              stage.kind == FinancialReportReleaseControlStageKind.signOff)
          .status,
      FinancialReportReleaseControlStageStatus.actionNeeded,
    );
    expect(
      summary.stages
          .singleWhere((stage) =>
              stage.kind == FinancialReportReleaseControlStageKind.distribution)
          .status,
      FinancialReportReleaseControlStageStatus.blocked,
    );
    expect(summary.nextAction, contains('sign-offs'));
  });

  test('sent but unacknowledged required distribution is distinct from sign-off', () {
    final summary = service.summarize(
      signOffItems: [_signOff()],
      distributionItems: [
        _distribution(status: FinancialReportReleaseDistributionStatus.sent),
      ],
      packageIntegrity: _integrity(),
      asOf: _asOf,
    );

    expect(summary.signOffComplete, isTrue);
    expect(summary.distributionComplete, isFalse);
    expect(summary.releaseComplete, isFalse);
    expect(
      summary.stages
          .singleWhere((stage) =>
              stage.kind == FinancialReportReleaseControlStageKind.signOff)
          .status,
      FinancialReportReleaseControlStageStatus.complete,
    );
    expect(
      summary.stages
          .singleWhere((stage) =>
              stage.kind == FinancialReportReleaseControlStageKind.distribution)
          .status,
      FinancialReportReleaseControlStageStatus.actionNeeded,
    );
    expect(summary.nextAction, contains('acknowledgements'));
  });

  test('package integrity failure blocks release and distribution', () {
    final summary = service.summarize(
      signOffItems: [_signOff()],
      distributionItems: [_distribution()],
      packageIntegrity: _integrity(
        status: FinancialReportPackageIntegrityStatus.changed,
      ),
      asOf: _asOf,
    );

    expect(summary.packageVerified, isFalse);
    expect(summary.signOffComplete, isTrue);
    expect(summary.distributionComplete, isTrue);
    expect(summary.releaseComplete, isFalse);
    expect(
      summary.stages
          .singleWhere((stage) =>
              stage.kind ==
              FinancialReportReleaseControlStageKind.packageIntegrity)
          .status,
      FinancialReportReleaseControlStageStatus.blocked,
    );
    expect(
      summary.stages
          .singleWhere((stage) =>
              stage.kind == FinancialReportReleaseControlStageKind.distribution)
          .status,
      FinancialReportReleaseControlStageStatus.blocked,
    );
    expect(summary.nextAction, contains('changed'));
  });

  test('release completes only when all independent controls are complete', () {
    final summary = service.summarize(
      signOffItems: [_signOff()],
      distributionItems: [_distribution()],
      packageIntegrity: _integrity(),
      asOf: _asOf,
    );

    expect(summary.packageVerified, isTrue);
    expect(summary.signOffComplete, isTrue);
    expect(summary.distributionComplete, isTrue);
    expect(summary.releaseComplete, isTrue);
    expect(summary.completionRatio, 1);
    expect(
      summary.stages.every((stage) =>
          stage.status == FinancialReportReleaseControlStageStatus.complete),
      isTrue,
    );
  });

  test('optional sign-off does not block release', () {
    final summary = service.summarize(
      signOffItems: [
        _signOff(signed: false, requiredBeforeRelease: false),
      ],
      distributionItems: [_distribution()],
      packageIntegrity: _integrity(),
      asOf: _asOf,
    );

    expect(summary.signOffComplete, isTrue);
    expect(summary.releaseComplete, isTrue);
  });
}
