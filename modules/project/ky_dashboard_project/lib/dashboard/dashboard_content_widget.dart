import 'package:alhambra_charts_tenun/alhambra_charts_tenun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_admin/states/dashboard_provider.dart';

import '../analytics/project_analytics_provider.dart';
import 'analytic_screen.dart' show ProjectAnalyticsQueryFactory;
import '../ecommerce/order/order_screen_table.dart';
import '../../app/widgets/default_section.dart';
import '../../app/widgets/recent_activity.dart';
import 'analytic_screen.dart';
import 'chart_section.dart';
import 'stat/stat_grid.dart';

class DashboardContentWidget extends ConsumerWidget {
  const DashboardContentWidget({
    this.chartCatalog,
    this.analyticsProvider,
    this.analyticsTimeZone = 'UTC',
    this.analyticsQueryFactory,
    super.key,
  });

  /// Host-authorized source of Tenun chart definitions.
  final TenunChartCatalog? chartCatalog;

  /// Host-owned provider for typed visitor analytics summaries.
  final ProjectAnalyticsProvider? analyticsProvider;

  /// IANA timezone used for calendar boundaries and grouping.
  final String analyticsTimeZone;
  final ProjectAnalyticsQueryFactory? analyticsQueryFactory;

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
          if (currentPage == 'Analytics')
            AnalyticScreen(
              catalog: chartCatalog,
              analyticsProvider: analyticsProvider,
              timeZone: analyticsTimeZone,
              queryFactory: analyticsQueryFactory,
            ),
          if (currentPage == 'Orders') const OrderScreen(),
          if (currentPage != 'Dashboard' &&
              currentPage != 'Analytics' &&
              currentPage != 'Orders')
            DefaultSection(),
        ],
      ),
    );
  }
}
