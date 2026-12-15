import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/gantt_task.dart';
import '../models/gantt_schedule_activity.dart';
import '../models/gantt_schedule_activity_page.dart';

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

/// Host-approved task identity allocation for create operations.
///
/// IDs must be globally unique within the host's schedule identity domain.
/// Gantt never creates IDs from timestamps, labels, or local counters.
abstract interface class GanttScheduleTaskIdSource {
  String nextTaskId();
}

/// Missing task identity allocation is an explicit integration limitation.
final ganttScheduleTaskIdSourceProvider = Provider<GanttScheduleTaskIdSource?>(
  (ref) => null,
);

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

/// Result of one attempt to execute a logical schedule operation.
enum GanttScheduleOperationOutcome {
  succeeded,
  retryableFailure,
  revisionConflict,
  busy,
}

/// Shared in-memory lifecycle for all Gantt schedule command surfaces.
///
/// A failed/ambiguous attempt retains the exact operation so retry cannot
/// accidentally allocate a new idempotency key or change its payload. A
/// definitive revision conflict clears it because the snapshot is stale.
/// This session is intentionally not crash-safe; hosts needing recovery across
/// route/process loss must persist an operation journal outside Gantt.
class GanttScheduleOperationSession {
  GanttScheduleCommandOperation? _pendingOperation;
  bool _inFlight = false;
  Object? _lastError;
  GanttScheduleCommandResult? _lastResult;

  GanttScheduleCommandOperation? get pendingOperation => _pendingOperation;
  bool get inFlight => _inFlight;
  Object? get lastError => _lastError;
  GanttScheduleCommandResult? get lastResult => _lastResult;
  bool get canStart => !_inFlight && _pendingOperation == null;
  bool get canRetry => !_inFlight && _pendingOperation != null;

  Future<GanttScheduleOperationOutcome> submit({
    required GanttScheduleCommandOperation operation,
    required GanttScheduleCommandDispatcher dispatcher,
  }) async {
    if (!canStart) return GanttScheduleOperationOutcome.busy;
    _pendingOperation = operation;
    _lastError = null;
    _lastResult = null;
    return _attempt(dispatcher);
  }

  /// Restores a journaled operation after process/route restart.
  /// Returns false when this session is already occupied.
  bool restore(GanttScheduleCommandOperation operation) {
    if (!canStart) return false;
    _pendingOperation = operation;
    _lastError = null;
    _lastResult = null;
    return true;
  }

  /// Discards a reserved operation only when it is the same object and has
  /// not started executing. Used when the write-ahead journal cannot be saved.
  void discardPending(GanttScheduleCommandOperation operation) {
    if (!_inFlight && identical(_pendingOperation, operation)) {
      _pendingOperation = null;
      _lastError = null;
      _lastResult = null;
    }
  }

  Future<GanttScheduleOperationOutcome> retry(
    GanttScheduleCommandDispatcher dispatcher,
  ) async {
    if (!canRetry) return GanttScheduleOperationOutcome.busy;
    return _attempt(dispatcher);
  }

  Future<GanttScheduleOperationOutcome> _attempt(
    GanttScheduleCommandDispatcher dispatcher,
  ) async {
    final operation = _pendingOperation;
    if (operation == null || _inFlight) {
      return GanttScheduleOperationOutcome.busy;
    }
    _inFlight = true;
    _lastError = null;
    try {
      _lastResult = await operation.execute(dispatcher);
      _pendingOperation = null;
      return GanttScheduleOperationOutcome.succeeded;
    } on GanttScheduleRevisionConflictException catch (error) {
      _lastError = error;
      _pendingOperation = null;
      return GanttScheduleOperationOutcome.revisionConflict;
    } catch (error) {
      _lastError = error;
      // Keep the exact operation for an ambiguous failure/retry.
      return GanttScheduleOperationOutcome.retryableFailure;
    } finally {
      _inFlight = false;
    }
  }
}

/// Durable host-side storage for the exact pending logical operation.
///
/// Implementations must atomically replace the entry and persist the complete
/// typed command payload, project scope, and idempotency key before dispatch.
abstract interface class GanttScheduleOperationJournal {
  Future<GanttScheduleOperationJournalEntry?> readPending();
  /// Atomically stores [entry] only when no unresolved entry occupies this
  /// journal scope. Returns false instead of overwriting another operation.
  Future<bool> tryWritePending(GanttScheduleOperationJournalEntry entry);
  Future<void> clearPending(String idempotencyKey);
}

/// The journal stores one in-flight logical operation per Gantt schedule
/// editing session. Hosts may partition storage by tenant, workspace, user,
/// and schedule; that partitioning is mandatory in multi-tenant deployments.
class GanttScheduleOperationJournalEntry {
  const GanttScheduleOperationJournalEntry({
    required this.operation,
    this.schemaVersion = 1,
  });

  /// Version of the host's durable command-envelope representation.
  final int schemaVersion;
  final GanttScheduleCommandOperation operation;
  String get idempotencyKey => operation.command.idempotencyKey;
}

/// Authoritative result of reconciling an idempotency key with the host.
enum GanttScheduleReconciliationStatus {
  committed,
  notCommitted,
  revisionConflict,
  inProgress,
  unknown,
}

class GanttScheduleReconciliationResult {
  const GanttScheduleReconciliationResult({
    required this.status,
    this.commandResult,
  });

  final GanttScheduleReconciliationStatus status;
  final GanttScheduleCommandResult? commandResult;
}

/// Host lookup for the durable outcome of a previously dispatched operation.
///
/// The implementation must consult the same durable idempotency ledger used by
/// [GanttScheduleEditor.execute], not an eventually-consistent read model.
abstract interface class GanttScheduleOperationReconciler {
  Future<GanttScheduleReconciliationResult> reconcile(
    GanttScheduleCommandOperation operation,
  );
}

final ganttScheduleOperationJournalProvider =
    Provider<GanttScheduleOperationJournal?>((ref) => null);
final ganttScheduleOperationReconcilerProvider =
    Provider<GanttScheduleOperationReconciler?>((ref) => null);

enum GanttScheduleRecoveryOutcome {
  noPendingOperation,
  alreadyCommitted,
  replayed,
  revisionConflict,
  inProgress,
  unknown,
  unavailable,
}

/// Coordinates write-ahead journaling, command execution, and restart recovery.
///
/// Journal persistence must complete before a command is dispatched. A journal
/// entry is cleared only after a definitive success or revision conflict. An
/// ambiguous failure, in-progress request, or unknown reconciliation outcome
/// keeps the exact command for later reconciliation; it is never regenerated.
class GanttScheduleOperationRecoveryCoordinator {
  const GanttScheduleOperationRecoveryCoordinator({
    required this.journal,
    required this.reconciler,
    required this.session,
    required this.dispatcher,
  });

  final GanttScheduleOperationJournal? journal;
  final GanttScheduleOperationReconciler? reconciler;
  final GanttScheduleOperationSession session;
  final GanttScheduleCommandDispatcher dispatcher;

  Future<GanttScheduleOperationOutcome> submit(
    GanttScheduleCommandOperation operation,
  ) async {
    final store = journal;
    if (store == null) throw const GanttScheduleJournalUnavailableException();
    if (!session.restore(operation)) return GanttScheduleOperationOutcome.busy;
    try {
      final written = await store.tryWritePending(
        GanttScheduleOperationJournalEntry(operation: operation),
      );
      if (!written) {
        session.discardPending(operation);
        throw const GanttScheduleJournalOccupiedException();
      }
    } catch (_) {
      session.discardPending(operation);
      rethrow;
    }
    final outcome = await session.retry(dispatcher);
    await _clearIfDefinitive(store, operation, outcome);
    return outcome;
  }

  Future<GanttScheduleOperationOutcome> retry() async {
    final store = journal;
    final operation = session.pendingOperation;
    if (store == null) throw const GanttScheduleJournalUnavailableException();
    if (operation == null) return GanttScheduleOperationOutcome.busy;
    final outcome = await session.retry(dispatcher);
    await _clearIfDefinitive(store, operation, outcome);
    return outcome;
  }

  Future<GanttScheduleRecoveryOutcome> recover() async {
    final store = journal;
    final hostReconciler = reconciler;
    if (store == null || hostReconciler == null) {
      return GanttScheduleRecoveryOutcome.unavailable;
    }
    final entry = await store.readPending();
    if (entry == null) return GanttScheduleRecoveryOutcome.noPendingOperation;

    final reconciliation = await hostReconciler.reconcile(entry.operation);
    switch (reconciliation.status) {
      case GanttScheduleReconciliationStatus.committed:
        dispatcher.invalidateSnapshot(entry.operation.projectId);
        await store.clearPending(entry.idempotencyKey);
        return GanttScheduleRecoveryOutcome.alreadyCommitted;
      case GanttScheduleReconciliationStatus.revisionConflict:
        dispatcher.invalidateSnapshot(entry.operation.projectId);
        await store.clearPending(entry.idempotencyKey);
        return GanttScheduleRecoveryOutcome.revisionConflict;
      case GanttScheduleReconciliationStatus.inProgress:
        return GanttScheduleRecoveryOutcome.inProgress;
      case GanttScheduleReconciliationStatus.unknown:
        return GanttScheduleRecoveryOutcome.unknown;
      case GanttScheduleReconciliationStatus.notCommitted:
        if (!session.restore(entry.operation)) {
          return GanttScheduleRecoveryOutcome.inProgress;
        }
        final outcome = await session.retry(dispatcher);
        await _clearIfDefinitive(store, entry.operation, outcome);
        return switch (outcome) {
          GanttScheduleOperationOutcome.succeeded => GanttScheduleRecoveryOutcome.replayed,
          GanttScheduleOperationOutcome.revisionConflict => GanttScheduleRecoveryOutcome.revisionConflict,
          GanttScheduleOperationOutcome.retryableFailure => GanttScheduleRecoveryOutcome.unknown,
          GanttScheduleOperationOutcome.busy => GanttScheduleRecoveryOutcome.inProgress,
        };
    }
  }

  Future<void> _clearIfDefinitive(
    GanttScheduleOperationJournal store,
    GanttScheduleCommandOperation operation,
    GanttScheduleOperationOutcome outcome,
  ) async {
    if (outcome == GanttScheduleOperationOutcome.succeeded ||
        outcome == GanttScheduleOperationOutcome.revisionConflict) {
      await store.clearPending(operation.command.idempotencyKey);
    }
  }
}

class GanttScheduleJournalOccupiedException implements Exception {
  const GanttScheduleJournalOccupiedException();

  @override
  String toString() => 'Another unresolved schedule operation occupies the host journal.';
}

class GanttScheduleJournalUnavailableException implements Exception {
  const GanttScheduleJournalUnavailableException();

  @override
  String toString() => 'Gantt schedule operation journal is not configured by the host.';
}

/// Builds safe schedule operations from an observed host snapshot.
///
/// The caller must allocate the idempotency key once per user intent and keep
/// the returned operation for retries. This factory never generates keys.
class GanttScheduleCommandFactory {
  const GanttScheduleCommandFactory();

  /// Creates an operation for inspector edits from a host-observed task.
  /// Only editable fields may differ; identity, project scope, and revision
  /// remain anchored to the original snapshot.
  GanttScheduleCommandOperation updateTask({
    required GanttTask currentTask,
    required GanttTask proposedTask,
    required List<GanttTask> schedule,
    required String idempotencyKey,
    required String? projectId,
  }) {
    final revision = _requireRevision(currentTask);
    _requireKey(idempotencyKey);
    if (proposedTask.id != currentTask.id ||
        proposedTask.projectId != currentTask.projectId) {
      throw ArgumentError('Task identity and project scope cannot be changed.');
    }
    _validateTask(proposedTask);
    _validateDependency(proposedTask, schedule);
    final normalizedStart = _dateOnly(proposedTask.startDate);
    final normalizedEnd = _dateOnly(proposedTask.endDate);
    if (normalizedEnd.isBefore(normalizedStart)) {
      throw ArgumentError('Task end date cannot precede its start date.');
    }
    final normalizedTask = proposedTask.copyWith(
      startDate: normalizedStart,
      endDate: proposedTask.isMilestone ? normalizedStart : normalizedEnd,
      revision: revision,
    );
    return GanttScheduleCommandOperation(
      command: GanttScheduleUpdateTask(
        idempotencyKey: idempotencyKey,
        task: normalizedTask,
        expectedRevision: revision,
      ),
      projectId: projectId,
    );
  }

  /// Creates an operation for a new task. New tasks must not carry a host
  /// revision; the host assigns it when the create transaction commits.
  GanttScheduleCommandOperation createTask({
    required GanttTask task,
    required List<GanttTask> schedule,
    required String idempotencyKey,
    required String? projectId,
  }) {
    _requireKey(idempotencyKey);
    if (task.revision != null) {
      throw ArgumentError('A new task must not supply a host revision.');
    }
    if (schedule.any((existing) => existing.id == task.id)) {
      throw ArgumentError.value(task.id, 'task.id', 'Task ID already exists.');
    }
    _validateTask(task);
    _validateDependency(task, schedule);
    final start = _dateOnly(task.startDate);
    final end = _dateOnly(task.endDate);
    if (end.isBefore(start)) {
      throw ArgumentError('Task end date cannot precede its start date.');
    }
    final normalizedTask = task.copyWith(
      startDate: start,
      endDate: task.isMilestone ? start : end,
    );
    return GanttScheduleCommandOperation(
      command: GanttScheduleCreateTask(
        idempotencyKey: idempotencyKey,
        task: normalizedTask,
      ),
      projectId: projectId,
    );
  }

  /// Creates a revision-checked delete operation from the current snapshot.
  GanttScheduleCommandOperation deleteTask({
    required GanttTask task,
    required String idempotencyKey,
    required String? projectId,
  }) {
    final revision = _requireRevision(task);
    _requireKey(idempotencyKey);
    return GanttScheduleCommandOperation(
      command: GanttScheduleDeleteTask(
        idempotencyKey: idempotencyKey,
        taskId: task.id,
        expectedRevision: revision,
      ),
      projectId: projectId,
    );
  }

  String _requireRevision(GanttTask task) {
    final revision = task.revision;
    if (revision == null || revision.trim().isEmpty) {
      throw const GanttScheduleRevisionUnavailableException();
    }
    return revision;
  }

  void _requireKey(String key) {
    if (key.trim().isEmpty) {
      throw ArgumentError.value(key, 'idempotencyKey', 'Must be non-empty.');
    }
  }

  void _validateTask(GanttTask task) {
    if (task.id.trim().isEmpty || task.title.trim().isEmpty) {
      throw ArgumentError('Task ID and title must be non-empty.');
    }
    if (!task.progress.isFinite || task.progress < 0 || task.progress > 1) {
      throw ArgumentError.value(task.progress, 'progress', 'Must be between 0 and 1.');
    }
  }

  void _validateDependency(GanttTask task, List<GanttTask> schedule) {
    final dependencyId = task.dependsOn;
    if (dependencyId == null || dependencyId.trim().isEmpty) return;
    if (dependencyId == task.id) {
      throw ArgumentError('A task cannot depend on itself.');
    }
    final byId = <String, GanttTask>{for (final item in schedule) item.id: item};
    if (!byId.containsKey(dependencyId)) {
      throw ArgumentError.value(dependencyId, 'dependsOn', 'Dependency does not exist.');
    }
    var cursor = dependencyId;
    final visited = <String>{};
    while (true) {
      if (cursor == task.id) {
        throw ArgumentError('Dependency would create a cycle.');
      }
      if (!visited.add(cursor)) return; // Existing malformed cycle; host must resolve it.
      final next = byId[cursor]?.dependsOn;
      if (next == null || next.isEmpty) return;
      cursor = next;
    }
  }

  DateTime _dateOnly(DateTime value) => DateTime(value.year, value.month, value.day);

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


/// Raised when the host has not configured schedule activity reading.
class GanttScheduleActivityUnavailableException implements Exception {
  const GanttScheduleActivityUnavailableException();

  @override
  String toString() => 'Gantt schedule activity reader is not configured by the host.';
}

/// Host-owned, read-only activity source. Implementations enforce tenant,
/// workspace, principal, project, and event-visibility authorization.
///
/// Results should be ordered newest-first and bounded by [limit]. The host
/// must not expose private actor details or unauthorized task metadata.
abstract interface class GanttScheduleActivityReader {
  Future<List<GanttScheduleActivity>> readActivities({
    String? projectId,
    String? taskId,
    int limit = 20,
  });
}

/// Optional extension for hosts that support opaque-cursor activity pages.
abstract interface class GanttScheduleActivityPageReader
    implements GanttScheduleActivityReader {
  Future<GanttScheduleActivityPage> readActivityPage({
    required String projectId,
    String? cursor,
    int limit = 20,
  });
}

 It is optional for compatibility;
/// legacy readers expose a single page and cannot load older events.
final ganttScheduleActivityPageReaderProvider =
    Provider<GanttScheduleActivityPageReader?>((ref) {
  final reader = ref.watch(ganttScheduleActivityReaderProvider);
  return reader is GanttScheduleActivityPageReader ? reader : null;
});

/// Loads one page. The family key contains project scope and opaque cursor.
final ganttHostScheduleActivityPageProvider = FutureProvider.family<
    GanttScheduleActivityPage, (String, String?)>((ref, request) async {
  final (projectId, cursor) = request;
  final reader = ref.watch(ganttScheduleActivityReaderProvider);
  if (reader == null) {
    throw const GanttScheduleActivityUnavailableException();
  }

  final GanttScheduleActivityPage page;
  if (reader is GanttScheduleActivityPageReader) {
    page = await reader.readActivityPage(
      projectId: projectId,
      cursor: cursor,
      limit: _ganttScheduleActivityLimit,
    );
  } else {
    if (cursor != null) {
      throw const GanttScheduleActivityPaginationUnavailableException();
    }
    final items = await reader.readActivities(
      projectId: projectId,
      limit: _ganttScheduleActivityLimit,
    );
    page = GanttScheduleActivityPage(items: items);
  }

  _validateGanttScheduleActivities(page.items);
  if (page.consistency == GanttScheduleActivityConsistency.snapshotConsistent &&
      (page.snapshotId == null || page.snapshotId!.trim().isEmpty)) {
    throw const GanttScheduleActivityContractException(
      'snapshot-consistent activity pages require a non-blank snapshot ID',
    );
  }
  if (page.consistency == GanttScheduleActivityConsistency.bestEffort &&
      page.snapshotId != null) {
    throw const GanttScheduleActivityContractException(
      'best-effort activity pages must not advertise a snapshot ID',
    );
  }
  final nextCursor = page.nextCursor;
  if (nextCursor != null &&
      (nextCursor.trim().isEmpty || nextCursor == cursor || page.items.isEmpty)) {
    throw const GanttScheduleActivityContractException(
      'next cursor requires a non-empty page and must be non-blank and advance the current cursor',
    );
  }
  return page;
});

/// The host cursor has expired or no longer identifies a retained feed snapshot.
class GanttScheduleActivityCursorExpiredException implements Exception {
  const GanttScheduleActivityCursorExpiredException();

  @override
  String toString() => 'The schedule activity cursor has expired.';
}

/// The host no longer authorizes the current principal to read this feed.
class GanttScheduleActivityAccessDeniedException implements Exception {
  const GanttScheduleActivityAccessDeniedException();

  @override
  String toString() => 'Access to schedule activity is no longer authorized.';
}

class GanttScheduleActivityPaginationUnavailableException implements Exception {
  const GanttScheduleActivityPaginationUnavailableException();

  @override
  String toString() => 'The configured activity reader does not support pagination.';
}

/// Host-owned activity reader. Null means no activity source is configured.
final ganttScheduleActivityReaderProvider =
    Provider<GanttScheduleActivityReader?>((ref) => null);

/// Raised when a host activity reader violates the Gantt read contract.
class GanttScheduleActivityContractException implements Exception {
  const GanttScheduleActivityContractException(this.reason);

  final String reason;

  @override
  String toString() => 'Invalid Gantt schedule activity response: $reason';
}

const _ganttScheduleActivityLimit = 20;

/// Immutable recent activity for a project (or host-authorized portfolio).
/// Missing host configuration is an explicit error, never an empty history.
/// Invalid host responses fail closed rather than being silently sorted,
/// truncated, deduplicated, or repaired by the presentation package.
final ganttHostScheduleActivityProvider =
    FutureProvider.family<List<GanttScheduleActivity>, String?>(
      (ref, projectId) async {
        final reader = ref.watch(ganttScheduleActivityReaderProvider);
        if (reader == null) {
          throw const GanttScheduleActivityUnavailableException();
        }
        final activities = await reader.readActivities(
          projectId: projectId,
          limit: _ganttScheduleActivityLimit,
        );
        _validateGanttScheduleActivities(activities);
        return List<GanttScheduleActivity>.unmodifiable(activities);
      },
    );

void _validateGanttScheduleActivities(
  List<GanttScheduleActivity> activities,
) {
  if (activities.length > _ganttScheduleActivityLimit) {
    throw const GanttScheduleActivityContractException(
      'response exceeds the requested limit of 20 events',
    );
  }

  final eventIds = <String>{};
  DateTime? previousTimestamp;
  for (final activity in activities) {
    if (activity.eventId.trim().isEmpty) {
      throw const GanttScheduleActivityContractException(
        'event IDs must not be blank',
      );
    }
    if (!eventIds.add(activity.eventId)) {
      throw GanttScheduleActivityContractException(
        'duplicate event ID: ${activity.eventId}',
      );
    }
    if (activity.summary.trim().isEmpty) {
      throw GanttScheduleActivityContractException(
        'event ${activity.eventId} has a blank summary',
      );
    }
    final previous = previousTimestamp;
    if (previous != null && activity.occurredAt.isAfter(previous)) {
      throw const GanttScheduleActivityContractException(
        'events must be ordered newest-first by occurredAt',
      );
    }
    previousTimestamp = activity.occurredAt;
  }
}
