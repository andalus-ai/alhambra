import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DashboardMetricCard', () {
    testWidgets('renders neutral metric without invented comparison direction',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DashboardMetricCard(
              metric: DashboardMetric(
                label: 'Active projects',
                value: '24',
                icon: Icons.work_outline,
                comparisonLabel: 'Compared with previous period',
              ),
            ),
          ),
        ),
      );

      expect(find.text('Active projects'), findsOneWidget);
      expect(find.text('24'), findsOneWidget);
      expect(find.text('Compared with previous period'), findsOneWidget);
      expect(find.byIcon(Icons.trending_up), findsNothing);
      expect(find.byIcon(Icons.trending_down), findsNothing);
    });

    testWidgets('renders host-defined negative comparison', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DashboardMetricCard(
              metric: DashboardMetric(
                label: 'Overdue',
                value: '3',
                comparisonLabel: 'Increased by 2',
                changeIsPositive: false,
              ),
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.trending_down), findsOneWidget);
    });
  });

  testWidgets('metric grid adapts to the available width', (tester) async {
    await tester.view.physicalSize = const Size(1200, 800);
    await tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 1000,
            child: DashboardMetricGrid(
              metrics: List.generate(
                5,
                (index) => DashboardMetric(
                  label: 'Metric $index',
                  value: '$index',
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byType(DashboardMetricCard), findsNWidgets(5));
    final first = tester.getSize(find.byType(DashboardMetricCard).first);
    expect(first.width, greaterThan(200));
  });

  testWidgets('section renders description, actions and content', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DashboardSection(
            title: 'Portfolio',
            description: 'Project overview',
            actions: [TextButton(onPressed: () {}, child: const Text('View all'))],
            child: const Text('Section content'),
          ),
        ),
      ),
    );

    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('Project overview'), findsOneWidget);
    expect(find.text('View all'), findsOneWidget);
    expect(find.text('Section content'), findsOneWidget);
  });
}
