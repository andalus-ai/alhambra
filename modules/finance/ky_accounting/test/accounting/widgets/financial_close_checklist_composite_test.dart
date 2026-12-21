import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/models/financial_close_checklist.dart';
import 'package:ky_accounting/accounting/widgets/financial_close_checklist_item_components.dart';

void main() {
  Widget buildSubject(FinancialCloseChecklistItem item, {bool isDarkMode = false}) {
    return MaterialApp(
      theme: ThemeData(
        brightness: isDarkMode ? Brightness.dark : Brightness.light,
      ),
      home: Scaffold(
        body: Center(
          child: FinancialCloseChecklistItemCard(
            item: item,
            isDarkMode: isDarkMode,
          ),
        ),
      ),
    );
  }

  const itemWithAmount = FinancialCloseChecklistItem(
    id: 'trial-balance',
    title: 'Trial balance reconciled',
    description: 'Debit and credit totals agree for the selected period.',
    status: FinancialCloseItemStatus.ready,
    reference: 'TB-2026-12',
    amountLabel: 'IDR 125,000,000',
  );

  const itemWithoutAmount = FinancialCloseChecklistItem(
    id: 'bank-reconciliation',
    title: 'Bank reconciliation',
    description: 'Review the outstanding bank statement items.',
    status: FinancialCloseItemStatus.review,
    reference: 'BANK-2026-12',
  );

  testWidgets('checklist composite presents domain status and metadata', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(itemWithAmount));

    expect(find.text('Trial balance reconciled'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('TB-2026-12'), findsOneWidget);
    expect(find.text('IDR 125,000,000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('amount metadata is omitted when the model has no amount', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(itemWithoutAmount));

    expect(find.text('Bank reconciliation'), findsOneWidget);
    expect(find.text('Review'), findsOneWidget);
    expect(find.text('BANK-2026-12'), findsOneWidget);
    expect(find.text('IDR 125,000,000'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('blocked status mapping remains visible in dark presentation', (
    tester,
  ) async {
    const blockedItem = FinancialCloseChecklistItem(
      id: 'unposted-adjustments',
      title: 'Unposted adjustments',
      description: 'Resolve pending adjustments before closing.',
      status: FinancialCloseItemStatus.blocked,
      reference: 'ADJ-2026-12',
    );

    await tester.pumpWidget(buildSubject(blockedItem, isDarkMode: true));

    expect(find.text('Blocked'), findsOneWidget);
    expect(find.byIcon(Icons.warning_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
