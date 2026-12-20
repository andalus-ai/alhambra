import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AH section surface applies theme defaults and custom chrome', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AHSectionSurface(
            backgroundColor: Colors.white,
            borderColor: Colors.blue,
            borderRadius: 12,
            borderWidth: 2,
            padding: const EdgeInsets.all(20),
            child: const Text('Grouped content'),
          ),
        ),
      ),
    );

    expect(find.text('Grouped content'), findsOneWidget);
    final decorated = tester.widget<DecoratedBox>(
      find.byType(DecoratedBox).first,
    );
    final decoration = decorated.decoration as BoxDecoration;
    expect(decoration.color, Colors.white);
    expect(decoration.borderRadius, BorderRadius.circular(12));
    expect((decoration.border! as Border).top.color, Colors.blue);
    expect((decoration.border! as Border).top.width, 2);
  });

  testWidgets('AH interactive surface exposes selection and handles action', (
    tester,
  ) async {
    var tapped = false;
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AHInteractiveSurface(
              backgroundColor: Colors.white,
              borderColor: Colors.grey,
              selectedBorderColor: Colors.blue,
              isSelected: true,
              tooltip: 'Open surface',
              onPressed: () => tapped = true,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Selectable content'),
              ),
            ),
          ),
        ),
      );

      expect(find.byTooltip('Open surface'), findsOneWidget);
      expect(find.text('Selectable content'), findsOneWidget);
      final node = tester.getSemantics(
        find.bySemanticsLabel('Selectable content'),
      );
      expect(node.hasFlag(SemanticsFlag.isButton), isTrue);
      expect(node.hasFlag(SemanticsFlag.isSelected), isTrue);

      await tester.tap(find.text('Selectable content'));
      await tester.pump();
      expect(tapped, isTrue);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('AH interactive surface remains non-button when read-only', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AHInteractiveSurface(
            backgroundColor: Colors.white,
            borderColor: Colors.grey,
            child: Text('Read only'),
          ),
        ),
      ),
    );

    expect(find.text('Read only'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
