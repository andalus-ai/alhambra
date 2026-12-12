import 'package:flutter/widgets.dart';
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
          return const Center(child: Text('Loading charts…'));
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load charts.'),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _retry,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('Retry'),
                  ),
                ),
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
            return DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFFE1E5EA)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chart.title,
                      style: DefaultTextStyle.of(context).style.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    if (chart.description case final description?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 8),
                        child: Text(description),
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
