import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/models/financial_report_pack.dart';
import 'package:ky_accounting/accounting/models/financial_report_release_control.dart';
import 'package:ky_accounting/accounting/widgets/financial_report_pack_view.dart';

FinancialReportPack _reportPack() {
  return FinancialReportPack(
    entityName: 'Example Entity',
    frameworkName: 'SAK',
    jurisdiction: 'Indonesia',
    presentationCurrency: 'IDR',
    periodLabel: 'FY 2026',
    asOfLabel: '31 Dec 2026',
    periodStart: DateTime(2026),
    periodEnd: DateTime(2026, 12, 31),
    generatedAt: DateTime(2026, 12, 21),
    statements: const [],
    notes: const [],
    complianceItems: const [
      FinancialReportComplianceItem(
        id: 'control-1',
        title: 'Comparative information',
        description: 'Comparative information is present.',
        standardReference: 'PSAK 1',
        isSatisfied: true,
      ),
    ],
    metrics: const [],
  );
}

FinancialReportReleaseControlSummary _releaseSummary() {
  return const FinancialReportReleaseControlSummary(
    packageVerified: true,
    signOffComplete: false,
    distributionComplete: false,
    releaseComplete: false,
    completionRatio: 0.5,
    headline: 'Awaiting sign-off',
    nextAction: 'Complete the required sign-offs.',
    stages: [
      FinancialReportReleaseControlStage(
        kind: FinancialReportReleaseControlStageKind.signOff,
        title: 'Sign-off',
        status: FinancialReportReleaseControlStageStatus.actionNeeded,
        detail: 'One required sign-off remains.',
      ),
    ],
  );
}

void main() {
  testWidgets('keeps compliance and release governance distinct', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinancialReportPackView(
              pack: _reportPack(),
              releaseControlSummary: _releaseSummary(),
              isDarkMode: false,
              scrollable: false,
            ),
          ),
        ),
      ),
    );

    expect(find.text('SAK / IFRS Readiness'), findsOneWidget);
    expect(find.text('Release Control Summary'), findsOneWidget);
    expect(find.text('Awaiting sign-off'), findsOneWidget);
    expect(find.text('Complete the required sign-offs.'), findsOneWidget);
  });

  testWidgets('omits release governance when no summary is supplied', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinancialReportPackView(
              pack: _reportPack(),
              isDarkMode: false,
              scrollable: false,
            ),
          ),
        ),
      ),
    );

    expect(find.text('SAK / IFRS Readiness'), findsOneWidget);
    expect(find.text('Release Control Summary'), findsNothing);
  });
}
