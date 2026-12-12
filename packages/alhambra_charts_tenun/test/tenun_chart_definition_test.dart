import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TenunChartDefinition', () {
    test('copies and recursively freezes the JSON configuration', () {
      final source = <String, dynamic>{
        'type': 'bar',
        'series': [
          {
            'name': 'Revenue',
            'data': [10, 20],
          },
        ],
      };

      final chart = TenunChartDefinition(
        id: 'revenue',
        title: 'Revenue',
        jsonConfig: source,
      );
      source['type'] = 'line';

      expect(chart.jsonConfig['type'], 'bar');
      expect(
        () => chart.jsonConfig['series'][0]['data'].add(30),
        throwsUnsupportedError,
      );
    });

    test('rejects an absent chart type', () {
      expect(
        () => TenunChartDefinition(
          id: 'revenue',
          title: 'Revenue',
          jsonConfig: const {'series': []},
        ),
        throwsArgumentError,
      );
    });

    test('rejects non-finite numeric values', () {
      expect(
        () => TenunChartDefinition(
          id: 'revenue',
          title: 'Revenue',
          jsonConfig: const {
            'type': 'line',
            'series': [
              {
                'data': [double.infinity],
              },
            ],
          },
        ),
        throwsArgumentError,
      );
    });
  });

  group('TenunChartCatalogAdapter', () {
    test('bounds query size and returns immutable results', () async {
      final chart = TenunChartDefinition(
        id: 'revenue',
        title: 'Revenue',
        jsonConfig: const {'type': 'bar', 'series': []},
      );
      final adapter = TenunChartCatalogAdapter(
        query: ({required limit}) async => [chart],
      );

      final result = await adapter.readCharts(limit: 1);
      expect(result, hasLength(1));
      expect(() => result.add(chart), throwsUnsupportedError);
      await expectLater(adapter.readCharts(limit: 101), throwsArgumentError);
    });

    test('rejects duplicate chart IDs', () async {
      final chart = TenunChartDefinition(
        id: 'revenue',
        title: 'Revenue',
        jsonConfig: const {'type': 'bar', 'series': []},
      );
      final adapter = TenunChartCatalogAdapter(
        query: ({required limit}) async => [chart, chart],
      );

      await expectLater(adapter.readCharts(), throwsStateError);
    });
  });
}
