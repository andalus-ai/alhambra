import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LegacyChartConfigAdapter', () {
    test('converts numeric legacy series into Tenun JSON', () {
      final definition = LegacyChartConfigAdapter.toDefinition(
        id: 'weekly-sales',
        title: 'Weekly sales',
        chartType: 'line',
        legacyConfig: {
          'xAxis': {'type': 'category', 'data': ['Mon', 'Tue', 'Wed']},
          'series': [
            {
              'name': 'Revenue',
              'type': 'line',
              'data': [10, 20.5, 15],
              'color': '#2196F3',
            },
          ],
        },
      );
      expect(definition.title, 'Weekly sales');
      expect(definition.jsonConfig, {
        'type': 'line',
        'title': {'text': 'Weekly sales'},
        'xAxis': {'data': ['Mon', 'Tue', 'Wed']},
        'series': [
          {'name': 'Revenue', 'data': [10.0, 20.5, 15.0], 'color': '#2196F3'},
        ],
      });
    });

    test('uses named point values as category labels', () {
      final definition = LegacyChartConfigAdapter.toDefinition(
        id: 'mix',
        title: 'Product mix',
        chartType: 'pie',
        legacyConfig: {
          'series': [
            {
              'name': 'Share',
              'data': [
                {'name': 'A', 'value': 2},
                {'name': 'B', 'value': 3.5},
              ],
            },
          ],
        },
      );
      expect(definition.jsonConfig['xAxis'], {'data': ['A', 'B']});
      expect((definition.jsonConfig['series'] as List).single['data'], [2.0, 3.5]);
    });

    test('uses title from legacy title object', () {
      final definition = LegacyChartConfigAdapter.toDefinition(
        id: 'weekly',
        title: 'Fallback',
        chartType: 'bar',
        legacyConfig: {
          'title': {'text': 'Weekly total'},
          'series': [
            {'data': [1, 2]},
          ],
        },
      );
      expect(definition.title, 'Weekly total');
    });

    test('rejects unsupported advanced legacy options instead of dropping them', () {
      expect(
        () => LegacyChartConfigAdapter.toDefinition(
          id: 'stacked',
          title: 'Stacked',
          chartType: 'area',
          legacyConfig: {
            'series': [
              {'name': 'A', 'type': 'line', 'stack': 'Total', 'data': [1, 2]},
            ],
          },
        ),
        throwsArgumentError,
      );
    });

    test('rejects mismatched axis and series lengths', () {
      expect(
        () => LegacyChartConfigAdapter.toDefinition(
          id: 'invalid',
          title: 'Invalid',
          chartType: 'bar',
          legacyConfig: {
            'xAxis': {'data': ['A', 'B', 'C']},
            'series': [
              {'data': [1, 2]},
            ],
          },
        ),
        throwsArgumentError,
      );
    });

    test('rejects mixed chart types and non-finite values', () {
      expect(
        () => LegacyChartConfigAdapter.toDefinition(
          id: 'mixed',
          title: 'Mixed',
          chartType: 'line',
          legacyConfig: {
            'series': [
              {'type': 'bar', 'data': [1, 2]},
            ],
          },
        ),
        throwsArgumentError,
      );
      expect(
        () => LegacyChartConfigAdapter.toDefinition(
          id: 'invalid-number',
          title: 'Invalid',
          chartType: 'line',
          legacyConfig: {
            'series': [
              {'data': [double.nan]},
            ],
          },
        ),
        throwsArgumentError,
      );
    });


    test('does not mutate legacy input collections', () {
      final points = <int>[3, 1, 2];
      final config = <String, dynamic>{
        'series': [
          {'name': 'Count', 'data': points},
        ],
      };

      LegacyChartConfigAdapter.toDefinition(
        id: 'count',
        title: 'Count',
        chartType: 'bar',
        legacyConfig: config,
      );

      expect(points, [3, 1, 2]);
    });

    test('rejects mismatched categories across series', () {
      expect(
        () => LegacyChartConfigAdapter.toDefinition(
          id: 'mismatch',
          title: 'Mismatch',
          chartType: 'line',
          legacyConfig: {
            'series': [
              {
                'data': [
                  {'name': 'A', 'value': 1},
                  {'name': 'B', 'value': 2},
                ],
              },
              {
                'data': [
                  {'name': 'A', 'value': 3},
                  {'name': 'C', 'value': 4},
                ],
              },
            ],
          },
        ),
        throwsArgumentError,
      );
    });

  });
}
