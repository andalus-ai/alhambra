import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AH search field emits query and clears controller', (
    tester,
  ) async {
    final controller = TextEditingController();
    final queries = <String>[];
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AHSearchField(
            controller: controller,
            hintText: 'Search menu',
            onChanged: queries.add,
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'noodles');
    await tester.pump();
    expect(queries, contains('noodles'));
    expect(find.byTooltip('Clear search'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(queries.last, isEmpty);
    expect(find.byTooltip('Clear search'), findsNothing);
  });

  testWidgets('AH search field follows external controller updates', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'initial');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AHSearchField(
            controller: controller,
            onChanged: (_) {},
            width: 320,
            height: 48,
          ),
        ),
      ),
    );

    controller.text = 'restored query';
    await tester.pump();

    expect(find.text('restored query'), findsOneWidget);
    expect(find.byTooltip('Clear search'), findsOneWidget);
  });

  testWidgets('AH search field supports custom leading and trailing widgets', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'query');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AHSearchField(
            controller: controller,
            onChanged: (_) {},
            prefixIcon: const Icon(Icons.restaurant),
            trailing: const Icon(Icons.tune),
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.restaurant), findsOneWidget);
    expect(find.byIcon(Icons.tune), findsOneWidget);
    expect(find.byTooltip('Clear search'), findsNothing);
  });

  testWidgets('legacy SearchField keeps its API and syncs initial value', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchField(
            initialValue: 'first',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('first'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchField(
            initialValue: 'updated',
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('updated'), findsOneWidget);
  });
}
