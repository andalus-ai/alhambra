import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'tenun_chart_catalog.dart';
import 'tenun_charts_view.dart';

/// Optional compiled Alhambra plugin for Tenun-backed chart presentation.
///
/// The host supplies the authorized catalog. The plugin does not own
/// analytics data, report definitions, tenant scope, or persistence.
final class TenunChartsPlugin implements AlhambraPlugin {
  TenunChartsPlugin({required this.catalog});

  static const pluginId = 'andalus.visualization.tenun';
  static const viewId = 'andalus.visualization.tenun.charts';
  static const navigationId = 'andalus.visualization.tenun.navigation';
  static const capabilityChartRead = CapabilityId('analytics.chart.read');

  final TenunChartCatalog catalog;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Tenun Charts',
        version: '0.1.0',
        description: 'Optional chart presentation backed by Tenun.',
        capabilities: [capabilityChartRead],
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: viewId,
        ownerId: context.pluginId,
        title: 'Charts',
        preferredPlacement: ViewPlacement.main,
        builder: (_) => TenunChartsView(catalog: catalog),
      ),
    );
    context.ui.navigation.register(
      NavigationContribution(
        id: navigationId,
        ownerId: context.pluginId,
        groupId: BuiltInNavigationGroups.management.id,
        label: 'Charts',
        viewId: viewId,
        order: 70,
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}
