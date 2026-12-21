import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_fnb_ui/ky_fnb_ui.dart';

void main() {
  testWidgets('metric chip renders icon and label', (tester) async {
    await tester.pumpWidget(const _Harness(
      child: FnbMetricChip(icon: Icons.schedule_outlined, label: '14m average'),
    ));
    expect(find.byIcon(Icons.schedule_outlined), findsOneWidget);
    expect(find.text('14m average'), findsOneWidget);
  });

  testWidgets('outlined metric chip renders a border', (tester) async {
    await tester.pumpWidget(const _Harness(
      child: FnbMetricChip.outlined(icon: Icons.timer_outlined, label: '2 late'),
    ));
    final box = tester.widget<DecoratedBox>(find.descendant(
      of: find.byType(FnbMetricChip),
      matching: find.byType(DecoratedBox),
    ));
    expect((box.decoration as BoxDecoration).border, isNotNull);
  });

  testWidgets('status badge exposes tooltip', (tester) async {
    await tester.pumpWidget(const _Harness(
      child: FnbStatusBadge(
        icon: Icons.check_circle_outline,
        color: Colors.teal,
        tooltip: 'Review complete',
      ),
    ));
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
    await tester.longPress(find.byType(FnbStatusBadge));
    await tester.pumpAndSettle();
    expect(find.text('Review complete'), findsOneWidget);
  });

  testWidgets('status pill renders status copy', (tester) async {
    await tester.pumpWidget(const _Harness(
      child: FnbStatusPill(label: 'Limited', color: Colors.orange),
    ));
    expect(find.text('Limited'), findsOneWidget);
  });

  testWidgets('attention banner renders message and priority icon', (tester) async {
    await tester.pumpWidget(const _Harness(
      child: FnbAttentionBanner(
        message: 'Batch Sambal: Link to a menu item',
        color: Colors.red,
      ),
    ));
    expect(find.byIcon(Icons.priority_high_rounded), findsOneWidget);
    expect(find.text('Batch Sambal: Link to a menu item'), findsOneWidget);
  });
}

class _Harness extends StatelessWidget {
  const _Harness({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );
}
