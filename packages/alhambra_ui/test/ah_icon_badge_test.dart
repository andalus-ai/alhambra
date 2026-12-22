import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AHIconBadge uses theme semantic colors by default', (
    tester,
  ) async {
    const scheme = ColorScheme.light(
      secondaryContainer: Color(0xFFE1E5FF),
      onSecondaryContainer: Color(0xFF17245C),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorScheme: scheme),
        home: const Scaffold(
          body: AHIconBadge(icon: Icons.restaurant, semanticLabel: 'Restaurant'),
        ),
      ),
    );

    final badge = tester.widget<Container>(find.byType(Container).first);
    final decoration = badge.decoration! as BoxDecoration;
    final icon = tester.widget<Icon>(find.byType(Icon));

    expect(decoration.color, scheme.secondaryContainer);
    expect(decoration.borderRadius, BorderRadius.circular(8));
    expect(icon.color, scheme.onSecondaryContainer);
    expect(icon.semanticLabel, 'Restaurant');
  });

  testWidgets('AHIconBadge supports fixed size and consumer colors', (
    tester,
  ) async {
    const background = Color(0xFF123456);
    const foreground = Color(0xFFFFFFFF);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AHIconBadge(
            icon: Icons.table_bar,
            size: 40,
            iconSize: 20,
            backgroundColor: background,
            foregroundColor: foreground,
            borderRadius: 10,
          ),
        ),
      ),
    );

    final badge = tester.widget<Container>(find.byType(Container).first);
    final decoration = badge.decoration! as BoxDecoration;
    expect(badge.constraints, isNull);
    expect(badge.width, 40);
    expect(badge.height, 40);
    expect(decoration.color, background);
    expect(decoration.borderRadius, BorderRadius.circular(10));
    expect(tester.widget<Icon>(find.byType(Icon)).color, foreground);
  });

  testWidgets('AHIconBadge supports intrinsic padding', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AHIconBadge(
            icon: Icons.local_cafe,
            padding: EdgeInsets.all(12),
          ),
        ),
      ),
    );

    final badge = tester.widget<Container>(find.byType(Container).first);
    expect(badge.padding, const EdgeInsets.all(12));
    expect(badge.width, isNull);
    expect(badge.height, isNull);
  });
}
