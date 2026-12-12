import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/material.dart';

class ChartSection extends StatelessWidget {
  const ChartSection({this.catalog, super.key});

  /// Charts are supplied by the host's authorized analytics capability.
  ///
  /// A null catalog intentionally renders an integration prompt instead of
  /// showing fabricated local chart data.
  final TenunChartCatalog? catalog;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Performance Overview',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        if (catalog == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Connect the host analytics capability to display project '
                'performance charts.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          )
        else
          SizedBox(
            height: 560,
            child: TenunDashboardView(
              catalog: catalog!,
              limit: 3,
              chartHeight: 220,
            ),
          ),
      ],
    );
  }
}
