import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/gantt_task.dart';

/// Minimal project label data required by Gantt presentation.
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

/// A durable, idempotent schedule command.
///
/// The host must validate [expectedRevision] for updates/deletes and deduplicate
/// [idempotencyKey] across retries. Gantt does not infer either value.
sealed class GanttScheduleCommand {
  const GanttScheduleCommand({
    required this.idempotencyKey,
  });

  final String idempotencyKey;
}

/// Creates a task in the host-owned schedule.
final class GanttScheduleCreateTask extends GanttScheduleCommand {
  const GanttScheduleCreateTask({
    required super.idempotencyKey,
    required this.task,
  });

  final GanttTask task;
}

/// Replaces the editable task fields using optimistic concurrency.
final class GanttScheduleUpdateTask extends GanttScheduleCommand {
  const GanttScheduleUpdateTask({
    required super.idempotencyKey,
    required this.task,
    required this.expectedRevision,
  });

  final GanttTask task;
  final String expectedRevision;
}

/// Deletes a task using optimistic concurrency.
final class GanttScheduleDeleteTask extends GanttScheduleCommand {
  const GanttScheduleDeleteTask({
    required super.idempotencyKey,
    required this.taskId,
    required this.expectedRevision,
  });

  final String taskId;
  final String expectedRevision;
}

/// Result returned after the host accepts a schedule command.
class GanttScheduleCommandResult {
  const GanttScheduleCommandResult({required this.revision});

  /// New authoritative schedule revision returned by the host.
  final String revision;
}

/// Durable schedule commands implemented by the host.
///
/// Implementations enforce authorization, tenant scope, revision checks,
/// idempotency, transactional persistence, and audit/outbox requirements.
abstract interface class GanttScheduleEditor {
  Future<GanttScheduleCommandResult> execute(GanttScheduleCommand command);
}

/// Navigation actions supplied by the embedding application.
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

/// Host-owned durable schedule editor. Null means no host command handler is
/// configured; presentation must not treat local mutations as persisted.
final ganttScheduleEditorProvider = Provider<GanttScheduleEditor?>(
  (ref) => null,
);

/// Host-owned navigation callbacks. A host can override this provider when
/// composing Gantt into its route tree.
final ganttHostNavigationProvider = Provider<GanttHostNavigation>(
  (ref) => const GanttHostNavigation(),
);
