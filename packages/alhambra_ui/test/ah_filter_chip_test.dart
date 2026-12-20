import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AH filter chip renders count and reports selection', (
    tester,
  ) async {
    var selectedValue = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AHFilterChip(
            label: 'Pressure',
            count: 2,
            selected: false,
            onSelected: (selected) => selectedValue = selected,
          ),
        ),
      ),
    );

    expect(find.text('Pressure 2'), findsOneWidget);
    await tester.tap(find.text('Pressure 2'));
    await tester.pump();

    expect(selectedValue, isTrue);
  });

  testWidgets('AH filter chip supports custom copy and disabled state', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AHFilterChip(
            label: 'All items',
            selected: true,
            onSelected: null,
            selectedColor: Colors.amber,
          ),
        ),
      ),
    );

    expect(find.text('All items'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
