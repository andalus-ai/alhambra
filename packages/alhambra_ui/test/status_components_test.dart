import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget harness(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AlhambraTheme.light(),
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('AH status badge renders icon and accessible tooltip', (tester) async {
    await tester.pumpWidget(
      harness(
        const AHStatusBadge(
          icon: Icons.verified_outlined,
          color: Colors.green,
          tooltip: 'Verified',
        ),
      ),
    );
    expect(find.byIcon(Icons.verified_outlined), findsOneWidget);
    expect(find.byTooltip('Verified'), findsOneWidget);
    await tester.longPress(find.byTooltip('Verified'));
    await tester.pumpAndSettle();
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets('AH status pill truncates long labels within its width', (tester) async {
    await tester.pumpWidget(
      harness(
        const AHStatusPill(
          label: 'Awaiting quality and compliance review',
          color: Colors.orange,
          maxWidth: 120,
        ),
      ),
    );
    final text = tester.widget<Text>(find.text('Awaiting quality and compliance review'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(tester.getSize(find.byType(AHStatusPill)).width, lessThanOrEqualTo(120));
  });

  testWidgets('AH status pill exposes its label to assistive technology', (tester) async {
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    await tester.pumpWidget(
      harness(
        const AHStatusPill(
          label: 'Awaiting approval',
          color: Colors.orange,
          icon: Icons.hourglass_top,
        ),
      ),
    );
    expect(find.bySemanticsLabel('Awaiting approval'), findsOneWidget);
  });

  testWidgets('AH status pill supports borderless domain presentation overrides', (tester) async {
    await tester.pumpWidget(
      harness(
        const AHStatusPill(
          label: 'Busy',
          color: Colors.orange,
          backgroundColor: Color(0xFFFFF3D6),
          showBorder: false,
          textStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );

    final decoration = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(AHStatusPill),
        matching: find.byType(DecoratedBox),
      ),
    ).decoration as BoxDecoration;
    expect(decoration.border, isNull);
    expect(decoration.color, const Color(0xFFFFF3D6));
    final text = tester.widget<Text>(find.text('Busy'));
    expect(text.style?.fontSize, 14);
    expect(text.style?.fontWeight, FontWeight.w700);
  });

  testWidgets('AH metric chip supports outlined and theme-derived styling', (tester) async {
    await tester.pumpWidget(
      harness(
        const AHMetricChip.outlined(
          icon: Icons.timer_outlined,
          label: '14m average',
        ),
        theme: AlhambraTheme.dark(),
      ),
    );
    expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
    expect(find.text('14m average'), findsOneWidget);
    final decoration = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(AHMetricChip),
        matching: find.byType(DecoratedBox),
      ),
    ).decoration as BoxDecoration;
    expect(decoration.border, isNotNull);
  });

  testWidgets('EmptyState presents title, message, icon and actionable CTA', (tester) async {
    var actionTriggered = false;
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AlhambraTheme.light(),
        home: Scaffold(
          body: EmptyState(
            title: 'No invoices yet',
            message: 'Create an invoice to begin.',
            icon: Icons.receipt_long_outlined,
            action: ElevatedButton(
              onPressed: () => actionTriggered = true,
              child: const Text('Create invoice'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('No invoices yet'), findsOneWidget);
    expect(find.text('Create an invoice to begin.'), findsOneWidget);
    expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
    expect(find.bySemanticsLabel('No invoices yet'), findsOneWidget);
    await tester.tap(find.text('Create invoice'));
    expect(actionTriggered, isTrue);
  });

  testWidgets('EmptyState supports the no-message/no-action form', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(title: 'Nothing to review'),
        ),
      ),
    );
    expect(find.text('Nothing to review'), findsOneWidget);
    expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('legacy Alhambra names remain source-compatible', (tester) async {
    await tester.pumpWidget(
      harness(
        const Wrap(
          children: [
            AlhambraStatusBadge(icon: Icons.info_outline, color: Colors.blue),
            AlhambraStatusPill(label: 'Review', color: Colors.orange),
            AlhambraMetricChip(icon: Icons.inventory_2_outlined, label: '12 items'),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('generic components render in both light and dark themes', (tester) async {
    for (final theme in [AlhambraTheme.light(), AlhambraTheme.dark()]) {
      await tester.pumpWidget(
        harness(
          const Wrap(
            children: [
              AHStatusBadge(icon: Icons.info_outline, color: Colors.blue),
              AHStatusPill(label: 'Review', color: Colors.orange),
              AHMetricChip(icon: Icons.inventory_2_outlined, label: '12 items'),
            ],
          ),
          theme: theme,
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
