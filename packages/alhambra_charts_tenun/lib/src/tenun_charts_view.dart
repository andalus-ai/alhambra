import 'package:flutter/material.dart';
import 'package:tenun/tenun.dart';

import 'tenun_chart_catalog.dart';
import 'tenun_chart_definition.dart';

/// Dashboard-neutral chart browser backed by a host-authorized catalog.
class TenunChartsView extends StatefulWidget {
  const TenunChartsView({
    required this.catalog,
    super.key,
  });

  final TenunChartCatalog catalog;

  @override
  State<TenunChartsView> createState() => _TenunChartsViewState();
}

class _TenunChartsViewState extends State<TenunChartsView> {
  late Future<List<TenunChartDefinition>> _chartsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TenunChartsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.catalog, widget.catalog)) {
      _load();
    }
  }

  void _load() {
    _chartsFuture = widget.catalog.readCharts();
  }

  void _retry() {
    setState(_load);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<TenunChartDefinition>>(
      future: _chartsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load charts.'),
                const SizedBox(height: 8),
                TextButton(onPressed: _retry, child: const Text('Retry')),
              ],
            ),
          );
        }

        final charts = snapshot.data ?? const <TenunChartDefinition>[];
        if (charts.isEmpty) {
          return const Center(child: Text('No charts are available.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: charts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final chart = charts[index];
            return Card(
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chart.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (chart.description case final description?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: Text(description),
                      ),
                    const SizedBox(
                      height: 320,
                      child: _ChartRendererPlaceholder(),
                    ),
                    SizedBox(
                      height: 320,
                      child: TenunChart(
                        jsonConfig: chart.jsonConfig,
                        width: double.infinity,
                        height: 320,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ChartRendererPlaceholder extends StatelessWidget {
  const _ChartRendererPlaceholder();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
