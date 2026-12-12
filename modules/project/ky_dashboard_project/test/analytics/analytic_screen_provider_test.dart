import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_dashboard_project/analytics/project_analytics_overview.dart';
import 'package:ky_dashboard_project/analytics/project_analytics_provider.dart';
import 'package:ky_dashboard_project/analytics/project_analytics_query.dart';
import 'package:ky_dashboard_project/dashboard/analytic_screen.dart';

class _AnalyticsProvider implements ProjectAnalyticsProvider {
  ProjectAnalyticsQuery? lastQuery;

  @override
  Future<ProjectAnalyticsOverview> loadOverview(ProjectAnalyticsQuery query) async {
    lastQuery = query;
    return ProjectAnalyticsOverview(
      generatedAtUtc: DateTime.utc(2026, 12, 12),
      metrics: [
        ProjectAnalyticsMetric(
          id: 'visitors',
          label: 'Visitors',
          value: 1250,
          format: ProjectAnalyticsMetricFormat.count,
          comparisonValue: 1000,
          comparisonLabel: 'previous period',
          changeIsPositive: true,
        ),
      ],
      topPages: [
        ProjectAnalyticsPageRow(
          path: '/overview',
          views: 850,
          uniqueVisitors: 600,
        ),
      ],
      deviceBreakdown: [
        ProjectAnalyticsDeviceShare(device: 'Mobile', share: 0.65),
        ProjectAnalyticsDeviceShare(device: 'Desktop', share: 0.35),
      ],
    );
  }
}

void main() {
  testWidgets('renders host metrics, pages and device shares', (tester) async {
    final provider = _AnalyticsProvider();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: AnalyticScreen(
              analyticsProvider: provider,
              timeZone: 'Asia/Jakarta',
              queryFactory: (range, zone) => ProjectAnalyticsQuery(
                startUtc: DateTime.utc(range.start.year, range.start.month, range.start.day),
                endExclusiveUtc: DateTime.utc(range.end.year, range.end.month, range.end.day)
                    .add(const Duration(days: 1)),
                timeZone: zone,
              ),
              initialRange: DateTimeRange(
                start: DateTime(2026, 12, 1),
                end: DateTime(2026, 12, 12),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Visitors'), findsOneWidget);
    expect(find.text('1,250'), findsNothing);
    expect(find.text('1250'), findsOneWidget);
    expect(find.text('/overview'), findsOneWidget);
    expect(find.text('Mobile'), findsOneWidget);
    expect(provider.lastQuery, isNotNull);
    expect(provider.lastQuery!.timeZone, 'Asia/Jakarta');
    expect(provider.lastQuery!.startUtc, DateTime.utc(2026, 12, 1));
    expect(provider.lastQuery!.endExclusiveUtc, DateTime.utc(2026, 12, 13));
  });

  testWidgets('shows explicit integration prompt without a provider', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: AnalyticScreen()),
        ),
      ),
    );

    expect(
      find.text('Connect a host ProjectAnalyticsProvider to load visitor metrics.'),
      findsOneWidget,
    );
  });
}
