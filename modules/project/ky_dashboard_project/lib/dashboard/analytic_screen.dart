import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/material.dart';

/// Analytics presentation backed by chart definitions supplied by the host.
///
/// Visitor metrics, page statistics and device breakdowns are deliberately
/// not synthesized here. The host analytics capability owns those read models
/// and returns only charts authorized for the active principal and scope.
class AnalyticScreen extends StatelessWidget {
  const AnalyticScreen({this.catalog, super.key});

  final TenunChartCatalog? catalog;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Visitor Analytics',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        if (catalog == null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Connect the host analytics capability to display visitor '
                'analytics.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          )
        else
          SizedBox(
            height: 720,
            child: TenunDashboardView(
              catalog: catalog!,
              limit: 12,
              chartHeight: 240,
            ),
          ),
      ],
    );
  }
}
