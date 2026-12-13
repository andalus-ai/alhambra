import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_gantt/gantt/screens/gantt_dashboard_screen.dart';
import 'package:ky_gantt/gantt/screens/gantt_screen.dart';
import 'package:ky_gantt/ky_gantt.dart';

/// Compiled adapter that exposes KY Gantt through Alhambra's existing plugin
/// lifecycle and contribution registries.
///
/// The host supplies the reader and project summaries. Gantt never creates or
/// owns the host's project persistence, tenant scope, or authorization.
final class GanttPlugin implements AlhambraPlugin {
  GanttPlugin({
    required this.scheduleReader,
    required this.projects,
  });

  static const pluginId = 'andalus.project.gantt';
  static const chartViewId = 'andalus.project.gantt.chart';
  static const dashboardViewId = 'andalus.project.gantt.dashboard';
  static const navigationGroupId = 'andalus.project.gantt.group';

  final GanttScheduleReader scheduleReader;
  final List<GanttProjectSummary> projects;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Gantt',
        version: '1.0.0',
        description: 'Project schedule visualization and planning.',
      );

  List<Override> get _hostOverrides => [
        ganttScheduleReaderProvider.overrideWithValue(scheduleReader),
        ganttProjectSummariesProvider.overrideWithValue(
          List<GanttProjectSummary>.unmodifiable(projects),
        ),
        ganttHostNavigationProvider.overrideWithValue(
          const GanttHostNavigation(),
        ),
      ];

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: chartViewId,
        ownerId: pluginId,
        title: 'Gantt Chart',
        icon: Icons.view_timeline_outlined,
        defaultRegion: UiRegion.mainWorkbench,
        builder: (_) => ProviderScope(
          overrides: _hostOverrides,
          child: const GanttChartScreen(),
        ),
      ),
    );
    context.ui.views.register(
      ViewContribution(
        id: dashboardViewId,
        ownerId: pluginId,
        title: 'Gantt Dashboard',
        icon: Icons.analytics_outlined,
        defaultRegion: UiRegion.mainWorkbench,
        builder: (_) => ProviderScope(
          overrides: _hostOverrides,
          child: const GanttDashboardScreen(),
        ),
      ),
    );

    context.ui.navigation.registerGroup(
      const NavigationGroup(
        id: navigationGroupId,
        title: 'PROJECT PLANNING',
        order: 30,
      ),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'andalus.project.gantt.chart.navigation',
        ownerId: pluginId,
        groupId: navigationGroupId,
        label: 'Gantt Chart',
        icon: Icons.view_timeline_outlined,
        viewId: chartViewId,
        contexts: {
          NavigationContext.home,
          NavigationContext.admin,
          NavigationContext.workspace,
        },
        order: 10,
      ),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'andalus.project.gantt.dashboard.navigation',
        ownerId: pluginId,
        groupId: navigationGroupId,
        label: 'Schedule Overview',
        icon: Icons.analytics_outlined,
        viewId: dashboardViewId,
        contexts: {
          NavigationContext.home,
          NavigationContext.admin,
          NavigationContext.workspace,
        },
        order: 20,
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {
    // Runtime removes the view and navigation contributions owned by pluginId.
  }
}
