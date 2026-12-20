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
