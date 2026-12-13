import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

/// Test-only host fixture. It models the boundaries an adapter must preserve;
/// it is deliberately not a production persistence implementation.
void main() {
  group('Gantt host conformance', () {
    test('duplicate idempotency key returns the original committed result', () async {
      final state = _SharedHostState();
      final host = _ReferenceHost(tenantId: 'tenant-a', state: state);
      final task = _task('task-1', projectId: 'project-1');
      final command = GanttScheduleCreateTask(
        task: task,
        idempotencyKey: 'create-1',
      );

      final first = await host.execute(command);
      final duplicate = await host.execute(command);

      expect(duplicate.revision, first.revision);
      expect(host.executionCount, 1);
      expect(state.tasksFor('tenant-a'), hasLength(1));
    });

    test('same idempotency key with a different payload is rejected', () async {
      final host = _ReferenceHost(
        tenantId: 'tenant-a',
        state: _SharedHostState(),
      );

      await host.execute(
        GanttScheduleCreateTask(
          task: _task('task-1', projectId: 'project-1'),
          idempotencyKey: 'create-1',
        ),
      );

      await expectLater(
        host.execute(
          GanttScheduleCreateTask(
            task: _task('task-2', projectId: 'project-1'),
            idempotencyKey: 'create-1',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(host.executionCount, 1);
    });

    test('stale update and delete revisions fail closed', () async {
      final host = _ReferenceHost(
        tenantId: 'tenant-a',
        state: _SharedHostState(),
      );
      await host.execute(
        GanttScheduleCreateTask(
          task: _task('task-1', projectId: 'project-1'),
          idempotencyKey: 'create-1',
        ),
      );

      await host.execute(
        GanttScheduleUpdateTask(
          task: _task(
            'task-1',
            projectId: 'project-1',
            title: 'Updated',
            revision: 'r1',
          ),
          expectedRevision: 'r1',
          idempotencyKey: 'update-1',
        ),
      );

      await expectLater(
        host.execute(
          GanttScheduleUpdateTask(
            task: _task(
              'task-1',
              projectId: 'project-1',
              title: 'Stale update',
              revision: 'r1',
            ),
            expectedRevision: 'r1',
            idempotencyKey: 'update-stale',
          ),
        ),
        throwsA(isA<GanttScheduleRevisionConflictException>()),
      );
      await expectLater(
        host.execute(
          GanttScheduleDeleteTask(
            taskId: 'task-1',
            expectedRevision: 'r1',
            idempotencyKey: 'delete-stale',
          ),
        ),
        throwsA(isA<GanttScheduleRevisionConflictException>()),
      );
    });

    test('tenant partitions isolate schedules, idempotency, and journals', () async {
      final state = _SharedHostState();
      final tenantA = _ReferenceHost(tenantId: 'tenant-a', state: state);
      final tenantB = _ReferenceHost(tenantId: 'tenant-b', state: state);
      final commandA = GanttScheduleCreateTask(
        task: _task('task-1', projectId: 'project-1'),
        idempotencyKey: 'same-key',
      );
      final commandB = GanttScheduleCreateTask(
        task: _task('task-1', projectId: 'project-1'),
        idempotencyKey: 'same-key',
      );

      await tenantA.execute(commandA);
      await tenantB.execute(commandB);

      expect(state.tasksFor('tenant-a'), hasLength(1));
      expect(state.tasksFor('tenant-b'), hasLength(1));
      expect(tenantA.executionCount, 1);
      expect(tenantB.executionCount, 1);

      final journalA = _ReferenceJournal(tenantId: 'tenant-a', state: state);
      final journalB = _ReferenceJournal(tenantId: 'tenant-b', state: state);
      final operation = GanttScheduleCommandOperation(
        command: commandA,
        projectId: 'project-1',
      );
      expect(
        await journalA.tryWritePending(
          GanttScheduleOperationJournalEntry(operation: operation),
        ),
        isTrue,
      );
      expect(await journalB.readPending(), isNull);
    });

    test('restart recovery reconciles a commit before retrying it', () async {
      final state = _SharedHostState();
      final host = _ReferenceHost(tenantId: 'tenant-a', state: state);
      final journal = _ReferenceJournal(tenantId: 'tenant-a', state: state);
      final command = GanttScheduleCreateTask(
        task: _task('task-1', projectId: 'project-1'),
        idempotencyKey: 'create-recover',
      );
      final operation = GanttScheduleCommandOperation(
        command: command,
        projectId: 'project-1',
      );
      final invalidations = <String?>[];
      final firstCoordinator = GanttScheduleOperationRecoveryCoordinator(
        journal: journal,
        reconciler: host,
        session: GanttScheduleOperationSession(),
        dispatcher: GanttScheduleCommandDispatcher(
          editor: _CommitThenFailEditor(host),
          invalidateSnapshot: invalidations.add,
        ),
      );

      expect(
        await firstCoordinator.submit(operation),
        GanttScheduleOperationOutcome.retryableFailure,
      );
      expect(await journal.readPending(), isNotNull);
      expect(state.tasksFor('tenant-a'), hasLength(1));
      expect(host.executionCount, 1);

      // A new coordinator/session represents a fresh route/process instance.
      final restartedCoordinator = GanttScheduleOperationRecoveryCoordinator(
        journal: journal,
        reconciler: host,
        session: GanttScheduleOperationSession(),
        dispatcher: GanttScheduleCommandDispatcher(
          editor: host,
          invalidateSnapshot: invalidations.add,
        ),
      );
      expect(
        await restartedCoordinator.recover(),
        GanttScheduleRecoveryOutcome.alreadyCommitted,
      );

      expect(await journal.readPending(), isNull);
      expect(host.executionCount, 1);
      expect(state.tasksFor('tenant-a'), hasLength(1));
      expect(invalidations, ['project-1']);
    });
  });
}

GanttTask _task(
  String id, {
  required String projectId,
  String title = 'Task',
  String? revision,
}) {
  return GanttTask(
    id: id,
    title: title,
    startDate: DateTime(2026, 12, 1),
    endDate: DateTime(2026, 12, 2),
    projectId: projectId,
    revision: revision,
  );
}

class _SharedHostState {
  final Map<String, Map<String, GanttTask>> schedules = {};
  final Map<String, Map<String, _LedgerEntry>> ledger = {};
  final Map<String, GanttScheduleOperationJournalEntry?> journals = {};
  int nextRevision = 0;

  Map<String, GanttTask> tasksFor(String tenantId) =>
      schedules.putIfAbsent(tenantId, () => <String, GanttTask>{});

  Map<String, _LedgerEntry> ledgerFor(String tenantId) =>
      ledger.putIfAbsent(tenantId, () => <String, _LedgerEntry>{});

  String nextRevisionValue() => 'r${++nextRevision}';
}

class _LedgerEntry {
  const _LedgerEntry(this.fingerprint, this.result);

  final String fingerprint;
  final GanttScheduleCommandResult result;
}

class _ReferenceHost implements GanttScheduleEditor, GanttScheduleOperationReconciler {
  _ReferenceHost({required this.tenantId, required this.state});

  final String tenantId;
  final _SharedHostState state;
  int executionCount = 0;

  @override
  Future<GanttScheduleCommandResult> execute(
    GanttScheduleCommand command,
  ) async {
    final key = command.idempotencyKey;
    final fingerprint = _fingerprint(command);
    final ledger = state.ledgerFor(tenantId);
    final previous = ledger[key];
    if (previous != null) {
      if (previous.fingerprint != fingerprint) {
        throw StateError('Idempotency key was reused with a different command.');
      }
      return previous.result;
    }

    executionCount++;
    final tasks = state.tasksFor(tenantId);
    switch (command) {
      case GanttScheduleCreateTask():
        if (tasks.containsKey(command.task.id)) {
          throw StateError('Task already exists.');
        }
        final revision = state.nextRevisionValue();
        tasks[command.task.id] = command.task.copyWith(revision: revision);
        final result = GanttScheduleCommandResult(revision: revision);
        ledger[key] = _LedgerEntry(fingerprint, result);
        return result;
      case GanttScheduleUpdateTask():
        final current = tasks[command.task.id];
        if (current == null || current.revision != command.expectedRevision) {
          throw const GanttScheduleRevisionConflictException();
        }
        final revision = state.nextRevisionValue();
        tasks[command.task.id] = command.task.copyWith(revision: revision);
        final result = GanttScheduleCommandResult(revision: revision);
        ledger[key] = _LedgerEntry(fingerprint, result);
        return result;
      case GanttScheduleDeleteTask():
        final current = tasks[command.taskId];
        if (current == null || current.revision != command.expectedRevision) {
          throw const GanttScheduleRevisionConflictException();
        }
        tasks.remove(command.taskId);
        final revision = state.nextRevisionValue();
        final result = GanttScheduleCommandResult(revision: revision);
        ledger[key] = _LedgerEntry(fingerprint, result);
        return result;
    }
  }

  @override
  Future<GanttScheduleReconciliationResult> reconcile(
    GanttScheduleCommandOperation operation,
  ) async {
    final entry = state.ledgerFor(tenantId)[operation.command.idempotencyKey];
    if (entry == null) {
      return const GanttScheduleReconciliationResult(
        status: GanttScheduleReconciliationStatus.notCommitted,
      );
    }
    if (entry.fingerprint != _fingerprint(operation.command)) {
      return const GanttScheduleReconciliationResult(
        status: GanttScheduleReconciliationStatus.unknown,
      );
    }
    return GanttScheduleReconciliationResult(
      status: GanttScheduleReconciliationStatus.committed,
      commandResult: entry.result,
    );
  }

  String _fingerprint(GanttScheduleCommand command) {
    return switch (command) {
      GanttScheduleCreateTask() => jsonEncode([
          'create',
          command.task.id,
          command.task.projectId,
          command.task.title,
          command.task.kind.name,
          command.task.progress,
          command.task.dependsOn,
          command.task.startDate.toIso8601String(),
          command.task.endDate.toIso8601String(),
        ]),
      GanttScheduleUpdateTask() => jsonEncode([
          'update',
          command.task.id,
          command.task.projectId,
          command.expectedRevision,
          command.task.title,
          command.task.kind.name,
          command.task.progress,
          command.task.dependsOn,
          command.task.startDate.toIso8601String(),
          command.task.endDate.toIso8601String(),
        ]),
      GanttScheduleDeleteTask() => jsonEncode([
          'delete',
          command.taskId,
          command.expectedRevision,
        ]),
    };
  }
}

class _ReferenceJournal implements GanttScheduleOperationJournal {
  _ReferenceJournal({required this.tenantId, required this.state});

  final String tenantId;
  final _SharedHostState state;

  @override
  Future<GanttScheduleOperationJournalEntry?> readPending() async =>
      state.journals[tenantId];

  @override
  Future<bool> tryWritePending(GanttScheduleOperationJournalEntry entry) async {
    if (state.journals[tenantId] != null) return false;
    state.journals[tenantId] = entry;
    return true;
  }

  @override
  Future<void> clearPending(String idempotencyKey) async {
    if (state.journals[tenantId]?.idempotencyKey == idempotencyKey) {
      state.journals[tenantId] = null;
    }
  }
}

class _CommitThenFailEditor implements GanttScheduleEditor {
  _CommitThenFailEditor(this.delegate);

  final GanttScheduleEditor delegate;
  bool _failed = false;

  @override
  Future<GanttScheduleCommandResult> execute(
    GanttScheduleCommand command,
  ) async {
    final result = await delegate.execute(command);
    if (!_failed) {
      _failed = true;
      throw StateError('Simulated lost response after host commit.');
    }
    return result;
  }
}
