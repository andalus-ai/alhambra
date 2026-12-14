import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/states/accounting_core_provider.dart';
import 'package:ky_accounting/accounting/widgets/posted_ledger_hydration_gate.dart';

void main() {
  Widget buildSubject(AsyncValue<void> status) {
    return ProviderScope(
      overrides: [
        postedLedgerHydrationStatusProvider.overrideWith((ref) => status),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: PostedLedgerHydrationGate(
            child: Text('authoritative ledger content'),
          ),
        ),
      ),
    );
  }

  testWidgets('does not render ledger content while hydration is loading', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(const AsyncLoading<void>()));

    expect(find.text('Loading posted ledger…'), findsOneWidget);
    expect(find.text('authoritative ledger content'), findsNothing);
  });

  testWidgets('does not render ledger content after hydration failure', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildSubject(AsyncError<void>(StateError('corrupt'), StackTrace.current)),
    );

    expect(find.text('Posted ledger unavailable'), findsOneWidget);
    expect(find.text('authoritative ledger content'), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('renders ledger content only after successful hydration', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(const AsyncData<void>(null)));

    expect(find.text('authoritative ledger content'), findsOneWidget);
    expect(find.text('Posted ledger unavailable'), findsNothing);
  });
}
