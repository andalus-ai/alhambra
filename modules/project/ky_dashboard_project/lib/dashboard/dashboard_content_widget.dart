import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_admin/states/dashboard_provider.dart';

import '../ecommerce/order/order_screen_table.dart';
import '../../app/widgets/default_section.dart';
import '../../app/widgets/recent_activity.dart';
import 'analytic_screen.dart';
import 'chart_section.dart';
import 'stat/stat_grid.dart';

class DashboardContentWidget extends ConsumerWidget {
  const DashboardContentWidget({this.chartCatalog, super.key});

  /// Host-authorized analytics data source for dashboard chart definitions.
  final TenunChartCatalog? chartCatalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = ref.watch(dashboardContentProvider);
    final currentPage = ref.watch(currentPageProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            content.title,
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          StatGrid(content: content),
          const SizedBox(height: 24),
          if (currentPage == 'Dashboard') ...[
            ChartSection(catalog: chartCatalog),
            const SizedBox(height: 24),
            const RecenTActivity(),
          ],
          if (currentPage == 'Analytics') ...[
            AnalyticScreen(catalog: chartCatalog),
          ],
          if (currentPage == 'Orders') ...[const OrderScreen()],
          if (currentPage != 'Dashboard' &&
              currentPage != 'Analytics' &&
              currentPage != 'Orders') ...[
            DefaultSection(),
          ],
        ],
      ),
    );
  }
}
