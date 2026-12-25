import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alhambra_ui/alhambra_ui.dart';

void main() {
  late TextEditingController controller;

  setUp(() {
    controller = TextEditingController();
  });

  tearDown(() {
    controller.dispose();
  });

  Widget buildSearch({
    AHSearchQuery query = const AHSearchQuery(page: 4),
    ValueChanged<AHSearchQuery>? onQueryChanged,
    ValueChanged<AHSearchQuery>? onSubmitted,
    AHSearchMode mode = AHSearchMode.simple,
    AHSearchFilterBuilder? advancedFilterBuilder,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: AHSearch(
          controller: controller,
          query: query,
          onQueryChanged: onQueryChanged ?? (_) {},
          onSubmitted: onSubmitted,
          mode: mode,
          advancedFilterBuilder: advancedFilterBuilder,
        ),
      ),
    );
  }

  testWidgets('simple mode renders the shared search field only',
      (tester) async {
    await tester.pumpWidget(buildSearch());

    expect(find.byType(TextField), findsOneWidget);
    expect(find.byTooltip('Advanced filters'), findsNothing);
  });

  testWidgets('text changes reset pagination and preserve other query data',
      (tester) async {
    AHSearchQuery? changed;
    const initial = AHSearchQuery(
      text: 'old',
      page: 4,
      pageSize: 40,
      sort: [AHSearchSort(field: 'updatedAt')],
    );

    await tester.pumpWidget(
      buildSearch(
        query: initial,
        onQueryChanged: (query) => changed = query,
      ),
    );

    await tester.enterText(find.byType(TextField), 'invoice');

    expect(changed?.text, 'invoice');
    expect(changed?.page, 1);
    expect(changed?.pageSize, 40);
    expect(changed?.sort.single.field, 'updatedAt');
  });

  testWidgets('advanced mode reveals the host-provided filter builder',
      (tester) async {
    await tester.pumpWidget(
      buildSearch(
        mode: AHSearchMode.advanced,
        advancedFilterBuilder: (context, query, onChanged) {
          return const Text('Host filter controls');
        },
      ),
    );

    expect(find.text('Host filter controls'), findsNothing);

    await tester.tap(find.byTooltip('Advanced filters'));
    await tester.pumpAndSettle();

    expect(find.text('Host filter controls'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide filters'));
    await tester.pumpAndSettle();

    expect(find.text('Host filter controls'), findsNothing);
  });

  testWidgets('submit receives the latest controller text',
      (tester) async {
    AHSearchQuery? submitted;

    await tester.pumpWidget(
      buildSearch(onSubmitted: (query) => submitted = query),
    );

    await tester.enterText(find.byType(TextField), 'purchase order');
    await tester.testTextInput.receiveAction(TextInputAction.search);

    expect(submitted?.text, 'purchase order');
    expect(submitted?.page, 1);
  });
}
