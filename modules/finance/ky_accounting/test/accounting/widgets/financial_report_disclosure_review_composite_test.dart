import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/models/financial_report_disclosure_review.dart';
import 'package:ky_accounting/accounting/widgets/financial_report_disclosure_review_list.dart';

void main() {
  const requirement = FinancialReportDisclosureRequirement(
    id: 'note-1-revenue',
    noteNumber: '1',
    title: 'Revenue recognition',
    description: 'Disclose the material revenue recognition policies.',
    standardReferences: ['PSAK 72', 'IFRS 15'],
    owner: 'Finance controller',
    priority: FinancialReportDisclosureRequirementPriority.required,
  );

  Widget buildSubject(FinancialReportDisclosureReviewItem item) {
    return MaterialApp(
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: Scaffold(
        body: Center(
          child: FinancialReportDisclosureReviewStatusGroup(
            item: item,
            colorScheme: ThemeData(colorSchemeSeed: Colors.indigo).colorScheme,
          ),
        ),
      ),
    );
  }

  testWidgets('required unresolved disclosure maps to Needs review', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSubject(const FinancialReportDisclosureReviewItem(
        requirement: requirement,
      )),
    );

    expect(find.text('Needs review'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
    expect(find.text('Finance controller'), findsOneWidget);
    expect(find.text('Note 1'), findsOneWidget);
    expect(find.text('PSAK 72'), findsOneWidget);
    expect(find.text('IFRS 15'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('approved resolution maps to Approved status', (tester) async {
    final item = FinancialReportDisclosureReviewItem(
      requirement: requirement,
      resolution: FinancialReportDisclosureResolution(
        requirementId: requirement.id,
        status: FinancialReportDisclosureResolutionStatus.approved,
        reviewer: 'Reviewer',
        reviewedAt: DateTime(2026, 12, 1),
        note: 'Reviewed.',
      ),
    );

    await tester.pumpWidget(buildSubject(item));

    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Needs review'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('advisory unresolved disclosure is not marked as blocking', (
    tester,
  ) async {
    const advisory = FinancialReportDisclosureRequirement(
      id: 'note-2-segment',
      noteNumber: '2',
      title: 'Segment information',
      description: 'Provide segment information when applicable.',
      standardReferences: [],
      owner: 'Reporting team',
      priority: FinancialReportDisclosureRequirementPriority.advisory,
    );

    await tester.pumpWidget(
      buildSubject(const FinancialReportDisclosureReviewItem(
        requirement: advisory,
      )),
    );

    expect(find.text('Advisory'), findsOneWidget);
    expect(find.text('Needs review'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
