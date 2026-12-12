import 'tenun_chart_definition.dart';

/// Host-authorized read port for chart definitions.
abstract interface class TenunChartCatalog {
  Future<List<TenunChartDefinition>> readCharts({int limit = 25});
}

/// Query callback implemented by the host's analytics/reporting capability.
typedef TenunChartQuery = Future<List<TenunChartDefinition>> Function({
  required int limit,
});

/// Bounded adapter around a host-owned chart query.
final class TenunChartCatalogAdapter implements TenunChartCatalog {
  TenunChartCatalogAdapter({required this.query});

  static const maximumPageSize = 100;

  final TenunChartQuery query;

  @override
  Future<List<TenunChartDefinition>> readCharts({int limit = 25}) async {
    if (limit < 1 || limit > maximumPageSize) {
      throw ArgumentError.value(
        limit,
        'limit',
        'Must be between 1 and $maximumPageSize.',
      );
    }

    final charts = await query(limit: limit);
    if (charts.length > limit) {
      throw StateError('Chart query returned more entries than requested.');
    }

    final ids = <String>{};
    for (final chart in charts) {
      if (!ids.add(chart.id)) {
        throw StateError('Chart query returned duplicate chart IDs.');
      }
    }
    return List<TenunChartDefinition>.unmodifiable(charts);
  }
}
