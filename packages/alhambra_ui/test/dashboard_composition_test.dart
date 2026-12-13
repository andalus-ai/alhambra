import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DashboardSectionContribution contribution(String id, String title) {
    return DashboardSectionContribution(
      id: id,
      title: title,
      builder: (_) => Text('content:$id'),
    );
  }

  testWidgets('renders only selected sections in profile order', (tester) async {
    final profile = DashboardProfile(
      id: 'project',
      sectionIds: ['project.tasks', 'project.health'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardComposition(
            profile: profile,
            contributions: [
              contribution('commerce.orders', 'Orders'),
              contribution('project.health', 'Project health'),
              contribution('project.tasks', 'My tasks'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('My tasks'), findsOneWidget);
    expect(find.text('Project health'), findsOneWidget);
    expect(find.text('Orders'), findsNothing);
    expect(
      tester.getTopLeft(find.text('My tasks')).dy,
      lessThan(tester.getTopLeft(find.text('Project health')).dy),
    );
  });

  testWidgets('ignores optional sections missing from product bundle',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardComposition(
            profile: DashboardProfile(
              id: 'project-finance',
              sectionIds: ['project.tasks', 'finance.summary'],
            ),
            contributions: [contribution('project.tasks', 'My tasks')],
          ),
        ),
      ),
    );

    expect(find.text('My tasks'), findsOneWidget);
    expect(find.text('finance.summary'), findsNothing);
  });

  testWidgets('uses host empty state when no selected contribution exists',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardComposition(
            profile: DashboardProfile(id: 'commerce', sectionIds: ['orders']),
            contributions: const [],
            emptyBuilder: (_) => const Text('No dashboard sections'),
          ),
        ),
      ),
    );

    expect(find.text('No dashboard sections'), findsOneWidget);
  });

  test('rejects duplicate and blank profile IDs', () {
    expect(
      () => DashboardProfile(id: 'project', sectionIds: ['tasks', 'tasks']),
      throwsArgumentError,
    );
    expect(
      () => DashboardProfile(id: ' ', sectionIds: const []),
      throwsArgumentError,
    );
  });

  test('first available contribution wins duplicate contribution IDs', () {
    final composition = DashboardComposition(
      profile: DashboardProfile(id: 'project', sectionIds: ['tasks']),
      contributions: [
        contribution('tasks', 'First'),
        contribution('tasks', 'Second'),
      ],
    );

    expect(composition.resolveSections().single.title, 'First');
  });
}
