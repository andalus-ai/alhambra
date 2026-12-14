import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_gantt/ky_gantt.dart' as ky;

import '../states/gantt_workspace_state.dart' as gantt;
import '../states/gantt_filter_provider.dart';
import '../widgets/gantt_baseline_variance_panel.dart';
import '../widgets/gantt_dependency_overview_panel.dart';
import '../widgets/gantt_overview_components.dart';
import '../widgets/gantt_schedule_focus_panel.dart';

/// Portfolio-level Gantt insights backed by the host's authoritative schedule.
class GanttDashboardScreen extends ConsumerWidget {
  const GanttDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snapshot = ref.watch(ky.ganttHostScheduleSnapshotProvider(null));
    final projects = ref.watch(ky.ganttProjectSummariesProvider);
    final navigation = ref.watch(ky.ganttHostNavigationProvider);
    final dateRange = ref.watch(gantt.dateRangeProvider);
    final projectNamesById = {
      for (final project in projects) project.id: project.name,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Gantt Dashboard')),
      body: SafeArea(
        child: snapshot.when(
          loading: () => const Center(
            child: CircularProgressIndicator.adaptive(),
          ),
          error: (error, _) => _ScheduleUnavailableState(
            error: error,
            onRetry: () => ref.invalidate(
              ky.ganttHostScheduleSnapshotProvider(null),
            ),
          ),
          data: (allTasks) {
            final tasks = filterGanttTasks(
              tasks: allTasks,
              dependencyTasks: allTasks,
            );
            return _DashboardContent(
              tasks: tasks,
              allTasks: allTasks,
              dateRange: dateRange,
              projectNamesById: projectNamesById,
              navigation: navigation,
            );
          },
        ),
      ),
    );
  }
}

class _ScheduleUnavailableState extends StatelessWidget {
  const _ScheduleUnavailableState({
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 40),
              const SizedBox(height: 12),
              Text(
                'Schedule data is unavailable',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Connect a host GanttScheduleReader to load the authoritative schedule. '
                'The dashboard will not substitute local demo or in-memory tasks.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: theme.textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.tasks,
    required this.allTasks,
    required this.dateRange,
    required this.projectNamesById,
    required this.navigation,
  });

  final List<ky.GanttTask> tasks;
  final List<ky.GanttTask> allTasks;
  final DateTimeRange dateRange;
  final Map<String, String> projectNamesById;
  final ky.GanttHostNavigation navigation;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TIMELINE INTELLIGENCE',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Gantt Dashboard',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Schedule health, dependency readiness, and baseline signals across active project work.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: navigation.openChart == null
                        ? null
                        : () => navigation.openChart!(),
                    icon: const Icon(Icons.view_timeline_outlined),
                    label: const Text('Full Chart'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              GanttOverviewSummaryGrid(
                tasks: tasks,
                dependencyTasks: allTasks,
                dateRange: dateRange,
              ),
              const SizedBox(height: 16),
              _GanttDashboardPanel(
                title: 'Schedule Focus',
                subtitle: 'Overdue, behind, and starting-soon work',
                icon: Icons.crisis_alert_outlined,
                child: GanttScheduleFocusPanel(
                  tasks: tasks,
                  dependencyTasks: allTasks,
                  projectNamesById: projectNamesById,
                  onTaskSelected: (taskId) =>
                      navigation.openChart?.call(taskId: taskId),
                  onProjectSelected: (projectId) =>
                      navigation.openProject?.call(projectId),
                ),
              ),
              const SizedBox(height: 16),
              _GanttDashboardPanel(
                title: 'Baseline Variance',
                subtitle: 'Expected pace vs actual task progress',
                icon: Icons.stacked_line_chart_outlined,
                child: GanttBaselineVariancePanel(
                  tasks: tasks,
                  projectNamesById: projectNamesById,
                ),
              ),
              const SizedBox(height: 16),
              _GanttDashboardPanel(
                title: 'Dependency Readiness',
                subtitle: 'Blocked, waiting, and ready predecessor links',
                icon: Icons.account_tree_outlined,
                child: GanttDependencyOverviewPanel(
                  tasks: tasks,
                  dependencyTasks: allTasks,
                  projectNamesById: projectNamesById,
                  onTaskSelected: (taskId) =>
                      navigation.openChart?.call(taskId: taskId),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GanttDashboardPanel extends StatelessWidget {
  const _GanttDashboardPanel({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Theme.of(context).textTheme.titleMedium),
                      Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
