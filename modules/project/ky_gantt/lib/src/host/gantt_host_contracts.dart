import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/gantt_task.dart';

/// Minimal project label data required by Gantt presentation.
///
/// This is deliberately not the host's project aggregate.
class GanttProjectSummary {
  const GanttProjectSummary({required this.id, required this.name});

  final String id;
  final String name;
}

/// Read-only schedule access supplied by the embedding application.
abstract interface class GanttScheduleReader {
  Future<List<GanttTask>> readTasks({String? projectId});
}

/// A durable schedule edit request.
///
/// [expectedRevision] allows the host to reject stale edits. [idempotencyKey]
/// lets the host deduplicate retries across process/network boundaries.
class GanttScheduleDateRangeChange {
  const GanttScheduleDateRangeChange({
    required this.taskId,
    required this.startDate,
    required this.endDate,
    required this.expectedRevision,
    required this.idempotencyKey,
  });

  final String taskId;
  final DateTime startDate;
  final DateTime endDate;
  final String expectedRevision;
  final String idempotencyKey;
}

/// Durable schedule commands implemented by the host.
///
/// Gantt's local interaction state is not a persistence mechanism. Hosts must
/// implement this port to save edits and enforce authorization, tenancy,
/// revision checks, and idempotency.
abstract interface class GanttScheduleEditor {
  Future<void> updateDateRange(GanttScheduleDateRangeChange change);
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

/// Host-owned schedule reader. Null means no host data source is configured.
final ganttScheduleReaderProvider = Provider<GanttScheduleReader?>(
  (ref) => null,
);

/// Host-owned durable schedule editor. Null means the screen must be treated
/// as read-only by the embedding application.
final ganttScheduleEditorProvider = Provider<GanttScheduleEditor?>(
  (ref) => null,
);

/// Host-owned navigation callbacks. A host can override this provider when
/// composing Gantt into its route tree.
final ganttHostNavigationProvider = Provider<GanttHostNavigation>(
  (ref) => const GanttHostNavigation(),
);
