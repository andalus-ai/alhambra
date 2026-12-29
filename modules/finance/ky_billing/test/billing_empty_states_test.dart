import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_billing/billing/widgets/billing_empty_state.dart';
import 'package:ky_billing/billing/widgets/billing_invoice_empty_state.dart';

void main() {
  group('BillingEmptyState', () {
    testWidgets('composes shared primitives and preserves caller action', (
      tester,
    ) async {
      var actionPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BillingEmptyState(
              title: 'Nothing to bill',
              message: 'There are no billable items.',
              icon: Icons.receipt_long_outlined,
              action: TextButton(
                onPressed: () => actionPressed = true,
                child: const Text('Refresh'),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(AHSectionSurface), findsOneWidget);
      expect(find.byType(AHIconBadge), findsOneWidget);
      expect(find.text('Nothing to bill'), findsOneWidget);
      expect(find.text('There are no billable items.'), findsOneWidget);

      await tester.tap(find.text('Refresh'));
      expect(actionPressed, isTrue);
    });

    testWidgets('uses theme surface defaults and caller color overrides', (
      tester,
    ) async {
      const background = Color(0xFF123456);
      const border = Color(0xFF654321);
      const iconBackground = Color(0xFFABCDEF);
      const iconForeground = Color(0xFF102030);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: BillingEmptyState(
              message: 'No items',
              icon: Icons.inbox_outlined,
              backgroundColor: background,
              borderColor: border,
              iconBackgroundColor: iconBackground,
              iconColor: iconForeground,
            ),
          ),
        ),
      );

      final surface = tester.widget<AHSectionSurface>(
        find.byType(AHSectionSurface),
      );
      final badge = tester.widget<AHIconBadge>(find.byType(AHIconBadge));

      expect(surface.backgroundColor, background);
      expect(surface.borderColor, border);
      expect(badge.backgroundColor, iconBackground);
      expect(badge.foregroundColor, iconForeground);
    });

    testWidgets('renders long localized copy under increased text scaling', (
      tester,
    ) async {
      const message =
          'No billable items are available for this account and selected '
          'period. Change the filters or try again after new activity arrives.';

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
            child: const Scaffold(
              body: SingleChildScrollView(
                child: BillingEmptyState(message: message),
              ),
            ),
          ),
        ),
      );

      expect(find.text(message), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('BillingInvoiceEmptyState', () {
    testWidgets('uses shared surface and icon with default invoice message', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: BillingInvoiceEmptyState()),
        ),
      );

      expect(find.byType(AHSectionSurface), findsOneWidget);
      expect(find.byType(AHIconBadge), findsOneWidget);
      expect(
        find.text('No invoices match the current filters'),
        findsOneWidget,
      );
    });

    testWidgets('preserves custom message and adapts to dark theme', (
      tester,
    ) async {
      const message = 'Tidak ada faktur untuk filter ini';

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Scaffold(
            body: BillingInvoiceEmptyState(message: message),
          ),
        ),
      );

      expect(find.text(message), findsOneWidget);
      final surface = tester.widget<AHSectionSurface>(
        find.byType(AHSectionSurface),
      );
      expect(surface.backgroundColor, isNull);
      expect(surface.borderColor, isNull);
      expect(tester.takeException(), isNull);
    });
  });
}
