import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Minimal project label data required by Gantt presentation.
///
/// This is deliberately not the host's project aggregate.
class GanttProjectSummary {
  const GanttProjectSummary({required this.id, required this.name});

  final String id;
  final String name;
}

/// Navigation actions supplied by the embedding application.
///
/// Gantt never assumes route names or imports a router implementation.
class GanttHostNavigation {
  const GanttHostNavigation({
    this.openDashboard,
    this.openChart,
    this.openProject,
  });

  final void Function()? openDashboard;
  final void Function({String? taskId})? openChart;
  final void Function(String projectId)? openProject;
}

/// Host-owned project labels used by the chart and dashboard.
final ganttProjectSummariesProvider = Provider<List<GanttProjectSummary>>(
  (ref) => const <GanttProjectSummary>[],
);

/// Host-owned navigation callbacks. A host can override this provider when
/// composing Gantt into its route tree.
final ganttHostNavigationProvider = Provider<GanttHostNavigation>(
  (ref) => const GanttHostNavigation(),
);
