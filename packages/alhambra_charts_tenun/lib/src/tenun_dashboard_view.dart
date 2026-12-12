import 'package:flutter/widgets.dart';
import 'package:tenun/tenun.dart';

import 'tenun_chart_catalog.dart';
import 'tenun_chart_definition.dart';

/// Responsive dashboard composition for a curated set of host-owned charts.
///
/// The host controls which definitions are returned by [catalog], including
/// tenant and principal authorization. This widget owns presentation only.
class TenunDashboardView extends StatefulWidget {
  const TenunDashboardView({
    required this.catalog,
    this.limit = 12,
    this.chartHeight = 240,
    super.key,
  }) : assert(limit > 0 && limit <= TenunChartCatalogAdapter.maximumPageSize),
       assert(chartHeight > 0);

  final TenunChartCatalog catalog;
  final int limit;
  final double chartHeight;

  @override
  State<TenunDashboardView> createState() => _TenunDashboardViewState();
}

class _TenunDashboardViewState extends State<TenunDashboardView> {
  late Future<List<TenunChartDefinition>> _chartsFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TenunDashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.catalog, widget.catalog) ||
        oldWidget.limit != widget.limit) {
      _load();
    }
  }

  void _load() {
    _chartsFuture = widget.catalog.readCharts(limit: widget.limit);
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
          return const Center(child: Text('Loading dashboard…'));
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Unable to load dashboard charts.'),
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
          return const Center(child: Text('No dashboard charts are available.'));
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1100
                ? 3
                : constraints.maxWidth >= 680
                ? 2
                : 1;

            return GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                mainAxisExtent: widget.chartHeight + 128,
              ),
              itemCount: charts.length,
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DefaultTextStyle.of(context).style.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (chart.description case final description?)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, bottom: 8),
                            child: Text(
                              description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          )
                        else
                          const SizedBox(height: 8),
                        Expanded(
                          child: TenunChart(
                            jsonConfig: chart.jsonConfig,
                            width: double.infinity,
                            height: widget.chartHeight,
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
      },
    );
  }
}
