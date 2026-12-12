import 'package:flutter_test/flutter_test.dart';
import 'package:ky_dashboard_project/analytics/project_analytics_overview.dart';
import 'package:ky_dashboard_project/analytics/project_analytics_query.dart';

void main() {
  group('ProjectAnalyticsQuery', () {
    test('requires a valid UTC half-open reporting window', () {
      expect(
        () => ProjectAnalyticsQuery(
          startUtc: DateTime.utc(2026, 1, 2),
          endExclusiveUtc: DateTime.utc(2026, 1, 1),
          timeZone: 'Asia/Jakarta',
        ),
        throwsArgumentError,
      );
      expect(
        () => ProjectAnalyticsQuery(
          startUtc: DateTime(2026, 1, 1),
          endExclusiveUtc: DateTime.utc(2026, 1, 2),
          timeZone: 'Asia/Jakarta',
        ),
        throwsArgumentError,
      );
    });
  });

  group('ProjectAnalyticsMetric', () {
    test('requires comparison metadata to be complete', () {
      expect(
        () => ProjectAnalyticsMetric(
          id: 'sessions',
          label: 'Sessions',
          value: 10,
          format: ProjectAnalyticsMetricFormat.count,
          comparisonValue: 8,
        ),
        throwsArgumentError,
      );
    });

    test('percentage metrics use a normalized ratio', () {
      expect(
        () => ProjectAnalyticsMetric(
          id: 'bounce-rate',
          label: 'Bounce rate',
          value: 32.1,
          format: ProjectAnalyticsMetricFormat.percentage,
        ),
        throwsArgumentError,
      );
    });

    test('does not infer positive direction without comparison', () {
      expect(
        () => ProjectAnalyticsMetric(
          id: 'bounce-rate',
          label: 'Bounce rate',
          value: 0.2,
          format: ProjectAnalyticsMetricFormat.percentage,
          changeIsPositive: true,
        ),
        throwsArgumentError,
      );
    });
  });

  test('rejects duplicate metric IDs and overallocated device shares', () {
    final metric = ProjectAnalyticsMetric(
      id: 'sessions',
      label: 'Sessions',
      value: 10,
      format: ProjectAnalyticsMetricFormat.count,
    );
    expect(
      () => ProjectAnalyticsOverview(
        generatedAtUtc: DateTime.utc(2026, 1, 2),
        metrics: [metric, metric],
        topPages: const [],
        deviceBreakdown: const [],
      ),
      throwsArgumentError,
    );
    expect(
      () => ProjectAnalyticsOverview(
        generatedAtUtc: DateTime.utc(2026, 1, 2),
        metrics: const [],
        topPages: const [],
        deviceBreakdown: [
          ProjectAnalyticsDeviceShare(device: 'mobile', share: 0.7),
          ProjectAnalyticsDeviceShare(device: 'desktop', share: 0.5),
        ],
      ),
      throwsArgumentError,
    );
  });
}
