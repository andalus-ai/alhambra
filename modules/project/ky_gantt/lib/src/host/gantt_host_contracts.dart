import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/gantt_task.dart';

/// Raised when a Gantt host has not configured schedule reading.
class GanttScheduleUnavailableException implements Exception {
  const GanttScheduleUnavailableException();

  @override
  String toString() => 'Gantt schedule reader is not configured by the host.';
}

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

/// Loads an immutable host snapshot for a project (or the host-wide schedule
/// when [projectId] is null). Missing host configuration is an explicit error,
/// never an empty schedule that could be mistaken for a valid result.
final ganttHostScheduleSnapshotProvider =
    FutureProvider.family<List<GanttTask>, String?>((ref, projectId) async {
      final reader = ref.watch(ganttScheduleReaderProvider);
      if (reader == null) {
        throw const GanttScheduleUnavailableException();
      }
      final tasks = await reader.readTasks(projectId: projectId);
      return List<GanttTask>.unmodifiable(tasks);
    });

/// Raised when a Gantt host has not configured durable schedule commands.
class GanttScheduleEditorUnavailableException implements Exception {
  const GanttScheduleEditorUnavailableException();

  @override
  String toString() => 'Gantt schedule editor is not configured by the host.';
}

/// Host-owned durable schedule editor. Null means no host command handler is
/// configured; presentation must not treat local mutations as persisted.
final ganttScheduleEditorProvider = Provider<GanttScheduleEditor?>(
  (ref) => null,
);

/// Executes durable schedule commands and refreshes the corresponding host
/// snapshot. The caller supplies a stable idempotency key and project scope.
///
/// The snapshot is invalidated after both success and failure: a failed request
/// can be ambiguous (for example, a transport failure after the host committed),
/// while a revision conflict must refresh the view before another edit.
class GanttScheduleCommandDispatcher {
  const GanttScheduleCommandDispatcher({
    required this.editor,
    required this.invalidateSnapshot,
  });

  final GanttScheduleEditor? editor;
  final void Function(String? projectId) invalidateSnapshot;

  Future<GanttScheduleCommandResult> execute({
    required GanttScheduleCommand command,
    required String? projectId,
  }) async {
    final hostEditor = editor;
    if (hostEditor == null) {
      throw const GanttScheduleEditorUnavailableException();
    }

    try {
      final result = await hostEditor.execute(command);
      invalidateSnapshot(projectId);
      return result;
    } catch (_) {
      invalidateSnapshot(projectId);
      rethrow;
    }
  }
}

/// Host-supplied source of unique operation keys for new user intents.
///
/// The caller invokes this once when a new gesture begins. The resulting key
/// is captured in a [GanttScheduleCommandOperation] and reused for retries.
abstract interface class GanttScheduleOperationKeySource {
  String nextKey();
}

/// Missing key generation is an explicit integration error. Gantt does not
/// invent timestamps or weak counters as idempotency keys.
final ganttScheduleOperationKeySourceProvider =
    Provider<GanttScheduleOperationKeySource?>((ref) => null);

/// A single logical operation, including the exact command and scope used
/// for every attempt. Retain this object while retrying; never rebuild it with
/// a new idempotency key after an ambiguous failure.
class GanttScheduleCommandOperation {
  const GanttScheduleCommandOperation({
    required this.command,
    required this.projectId,
  });

  final GanttScheduleCommand command;
  final String? projectId;

  Future<GanttScheduleCommandResult> execute(
    GanttScheduleCommandDispatcher dispatcher,
  ) {
    return dispatcher.execute(command: command, projectId: projectId);
  }
}

/// Builds safe schedule operations from an observed host snapshot.
///
/// The caller must allocate the idempotency key once per user intent and keep
/// the returned operation for retries. This factory never generates keys.
class GanttScheduleCommandFactory {
  const GanttScheduleCommandFactory();

  GanttScheduleCommandOperation updateTaskDateRange({
    required GanttTask task,
    required DateTime startDate,
    required DateTime endDate,
    required String idempotencyKey,
    required String? projectId,
  }) {
    final revision = task.revision;
    if (revision == null || revision.trim().isEmpty) {
      throw const GanttScheduleRevisionUnavailableException();
    }
    if (idempotencyKey.trim().isEmpty) {
      throw ArgumentError.value(
        idempotencyKey,
        'idempotencyKey',
        'Must be a non-empty stable key for this logical operation.',
      );
    }

    final normalizedStart = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );
    final normalizedEnd = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    );
    final orderedStart = normalizedStart.isAfter(normalizedEnd)
        ? normalizedEnd
        : normalizedStart;
    final orderedEnd = normalizedStart.isAfter(normalizedEnd)
        ? normalizedStart
        : normalizedEnd;
    final updatedTask = task.isMilestone
        ? task.copyWith(startDate: orderedStart, endDate: orderedStart)
        : task.copyWith(startDate: orderedStart, endDate: orderedEnd);

    return GanttScheduleCommandOperation(
      command: GanttScheduleUpdateTask(
        idempotencyKey: idempotencyKey,
        task: updatedTask,
        expectedRevision: revision,
      ),
      projectId: projectId,
    );
  }
}

/// Host adapters should throw this for a definitive optimistic-concurrency
/// conflict. The UI must refresh and require a new user intent/key rather than
/// retrying the stale command.
class GanttScheduleRevisionConflictException implements Exception {
  const GanttScheduleRevisionConflictException([this.message = 'Schedule revision conflict.']);

  final String message;

  @override
  String toString() => message;
}

/// Raised when an update cannot safely use a host-observed task revision.
class GanttScheduleRevisionUnavailableException implements Exception {
  const GanttScheduleRevisionUnavailableException();

  @override
  String toString() =>
      'Cannot update a schedule task without its host revision.';
}

/// Command dispatcher bound to the host editor and snapshot cache lifecycle.
final ganttScheduleCommandDispatcherProvider =
    Provider<GanttScheduleCommandDispatcher>((ref) {
      return GanttScheduleCommandDispatcher(
        editor: ref.watch(ganttScheduleEditorProvider),
        invalidateSnapshot: (projectId) {
          ref.invalidate(ganttHostScheduleSnapshotProvider(projectId));
        },
      );
    });

/// Host-owned navigation callbacks. A host can override this provider when
/// composing Gantt into its route tree.
final ganttHostNavigationProvider = Provider<GanttHostNavigation>(
  (ref) => const GanttHostNavigation(),
);
