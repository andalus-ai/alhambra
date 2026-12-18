import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

void main() {
  test('host project and navigation defaults do not assume application routes', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(ganttProjectSummariesProvider), isEmpty);
    expect(container.read(ganttHostNavigationProvider).openDashboard, isNull);
    expect(container.read(ganttHostNavigationProvider).openChart, isNull);
    expect(container.read(ganttHostNavigationProvider).openProject, isNull);
    expect(container.read(ganttScheduleReaderProvider), isNull);
    expect(container.read(ganttScheduleEditorProvider), isNull);
    expect(container.read(ganttScheduleOperationKeySourceProvider), isNull);
    expect(container.read(ganttScheduleTaskIdSourceProvider), isNull);
  });

  test('task copyWith can explicitly clear a dependency and preserve other fields', () {
    final task = GanttTask(
      id: 'task-dependency',
      title: 'Dependent task',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
      dependsOn: 'predecessor',
      projectId: 'project-1',
      revision: 'host-rev-4',
    );

    final cleared = task.copyWith(clearDependency: true);

    expect(cleared.dependsOn, isNull);
    expect(cleared.id, task.id);
    expect(cleared.projectId, task.projectId);
    expect(cleared.revision, task.revision);
    expect(cleared.title, task.title);
  });

  test('task copyWith rejects contradictory dependency arguments', () {
    final task = GanttTask(
      id: 'task-dependency',
      title: 'Dependent task',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
      dependsOn: 'predecessor',
    );

    expect(
      () => task.copyWith(dependsOn: 'other', clearDependency: true),
      throwsArgumentError,
    );
  });

  test('task copyWith preserves the host revision', () {
    final task = GanttTask(
      id: 'task-revision',
      title: 'Revisioned task',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
      revision: 'host-rev-12',
    );

    expect(task.copyWith(title: 'Renamed').revision, 'host-rev-12');
  });

  test('schedule snapshot fails explicitly when no host reader is configured', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await expectLater(
      container.read(ganttHostScheduleSnapshotProvider(null).future),
      throwsA(isA<GanttScheduleUnavailableException>()),
    );
  });

  test('schedule snapshot is project-scoped and immutable', () async {
    final expected = <GanttTask>[
      GanttTask(
        id: 'task-1',
        title: 'Host task',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 2),
        revision: 'r-4',
      ),
    ];
    final reader = _FakeScheduleReader(expected);
    final container = ProviderContainer(
      overrides: [ganttScheduleReaderProvider.overrideWithValue(reader)],
    );
    addTearDown(container.dispose);

    final snapshot = await container.read(
      ganttHostScheduleSnapshotProvider('project-7').future,
    );

    expect(reader.requestedProjectId, 'project-7');
    expect(snapshot.single.revision, 'r-4');
    expect(() => snapshot.add(expected.single), throwsUnsupportedError);
  });

  test('command dispatcher invalidates the scoped snapshot after success', () async {
    final editor = _FakeScheduleEditor();
    final invalidated = <String?>[];
    final dispatcher = GanttScheduleCommandDispatcher(
      editor: editor,
      invalidateSnapshot: invalidated.add,
    );
    final command = GanttScheduleDeleteTask(
      taskId: 'task-9',
      expectedRevision: 'rev-2',
      idempotencyKey: 'delete-retry-stable',
    );

    final result = await dispatcher.execute(
      command: command,
      projectId: 'project-9',
    );

    expect(result.revision, 'rev-3');
    expect(editor.commands, [same(command)]);
    expect(invalidated, ['project-9']);
  });

  test('command dispatcher invalidates snapshot after a host failure', () async {
    final invalidated = <String?>[];
    final dispatcher = GanttScheduleCommandDispatcher(
      editor: _FailingScheduleEditor(),
      invalidateSnapshot: invalidated.add,
    );

    await expectLater(
      dispatcher.execute(
        command: GanttScheduleDeleteTask(
          taskId: 'task-9',
          expectedRevision: 'stale-rev',
          idempotencyKey: 'delete-retry-stable',
        ),
        projectId: 'project-9',
      ),
      throwsA(isA<StateError>()),
    );

    expect(invalidated, ['project-9']);
  });

  test('command dispatcher invalidates and propagates revision conflicts', () async {
    final invalidated = <String?>[];
    final dispatcher = GanttScheduleCommandDispatcher(
      editor: _ConflictingScheduleEditor(),
      invalidateSnapshot: invalidated.add,
    );

    await expectLater(
      dispatcher.execute(
        command: GanttScheduleDeleteTask(
          taskId: 'task-9',
          expectedRevision: 'stale-rev',
          idempotencyKey: 'delete-conflict',
        ),
        projectId: 'project-9',
      ),
      throwsA(isA<GanttScheduleRevisionConflictException>()),
    );

    expect(invalidated, ['project-9']);
  });

  test('command dispatcher rejects missing host editor', () async {
    final dispatcher = GanttScheduleCommandDispatcher(
      editor: null,
      invalidateSnapshot: (_) {},
    );

    await expectLater(
      dispatcher.execute(
        command: GanttScheduleCreateTask(
          task: GanttTask(
            id: 'task-1',
            title: 'Create',
            startDate: DateTime(2026, 12, 1),
            endDate: DateTime(2026, 12, 2),
          ),
          idempotencyKey: 'create-1',
        ),
        projectId: null,
      ),
      throwsA(isA<GanttScheduleEditorUnavailableException>()),
    );
  });

  test('create command carries its idempotency key and task', () {
    final task = GanttTask(
      id: 'task-1',
      title: 'Prepare site',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 3),
    );
    final command = GanttScheduleCreateTask(
      task: task,
      idempotencyKey: 'create-1',
    );

    expect(command.task.id, 'task-1');
    expect(command.idempotencyKey, 'create-1');
  });

  test('update command requires an expected revision', () {
    final task = GanttTask(
      id: 'task-1',
      title: 'Prepare site',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 3),
    );
    final command = GanttScheduleUpdateTask(
      task: task,
      expectedRevision: 'revision-7',
      idempotencyKey: 'update-1',
    );

    expect(command.expectedRevision, 'revision-7');
    expect(command.idempotencyKey, 'update-1');
  });

  test('delete command requires task identity, revision, and idempotency', () {
    final command = GanttScheduleDeleteTask(
      taskId: 'task-1',
      expectedRevision: 'revision-8',
      idempotencyKey: 'delete-1',
    );

    expect(command.taskId, 'task-1');
    expect(command.expectedRevision, 'revision-8');
    expect(command.idempotencyKey, 'delete-1');
  });

  test('date range operation captures host revision and stable key', () {
    final task = GanttTask(
      id: 'task-1',
      title: 'Schedule',
      startDate: DateTime(2026, 12, 2),
      endDate: DateTime(2026, 12, 5),
      revision: 'host-r17',
    );

    final operation = const GanttScheduleCommandFactory()
        .updateTaskDateRange(
          task: task,
          startDate: DateTime(2026, 12, 8),
          endDate: DateTime(2026, 12, 6),
          idempotencyKey: 'gesture-42',
          projectId: 'project-1',
        );

    final command = operation.command as GanttScheduleUpdateTask;
    expect(operation.projectId, 'project-1');
    expect(command.idempotencyKey, 'gesture-42');
    expect(command.expectedRevision, 'host-r17');
    expect(command.task.startDate, DateTime(2026, 12, 6));
    expect(command.task.endDate, DateTime(2026, 12, 8));
    expect(command.task.revision, 'host-r17');
  });

  test('date range operation rejects tasks without a host revision', () {
    final task = GanttTask(
      id: 'task-no-revision',
      title: 'Unversioned',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
    );

    expect(
      () => const GanttScheduleCommandFactory().updateTaskDateRange(
        task: task,
        startDate: DateTime(2026, 12, 3),
        endDate: DateTime(2026, 12, 4),
        idempotencyKey: 'gesture-43',
        projectId: 'project-1',
      ),
      throwsA(isA<GanttScheduleRevisionUnavailableException>()),
    );
  });

  test('date range operation rejects blank idempotency keys', () {
    final task = GanttTask(
      id: 'task-1',
      title: 'Schedule',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
      revision: 'host-r1',
    );

    expect(
      () => const GanttScheduleCommandFactory().updateTaskDateRange(
        task: task,
        startDate: DateTime(2026, 12, 3),
        endDate: DateTime(2026, 12, 4),
        idempotencyKey: ' ',
        projectId: 'project-1',
      ),
      throwsArgumentError,
    );
  });

  test('retries reuse the exact same operation and idempotency key', () async {
    final task = GanttTask(
      id: 'task-1',
      title: 'Schedule',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
      revision: 'host-r1',
    );
    final operation = const GanttScheduleCommandFactory()
        .updateTaskDateRange(
          task: task,
          startDate: DateTime(2026, 12, 3),
          endDate: DateTime(2026, 12, 4),
          idempotencyKey: 'gesture-44',
          projectId: 'project-1',
        );
    final editor = _FakeScheduleEditor();
    final dispatcher = GanttScheduleCommandDispatcher(
      editor: editor,
      invalidateSnapshot: (_) {},
    );

    await operation.execute(dispatcher);
    await operation.execute(dispatcher);

    expect(editor.commands, hasLength(2));
    expect(identical(editor.commands[0], editor.commands[1]), isTrue);
    expect(editor.commands[0].idempotencyKey, 'gesture-44');
  });

  test('inspector update operation preserves identity and observed revision', () {
    final current = GanttTask(id: 'a', title: 'Old', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1', projectId: 'p');
    final proposed = current.copyWith(title: 'New', progress: 0.75, revision: 'untrusted');
    final operation = const GanttScheduleCommandFactory().updateTask(
      currentTask: current, proposedTask: proposed, schedule: [current],
      idempotencyKey: 'edit-a', projectId: 'p',
    );
    final command = operation.command as GanttScheduleUpdateTask;
    expect(command.expectedRevision, 'r1');
    expect(command.task.revision, 'r1');
    expect(command.task.title, 'New');
    expect(command.task.id, 'a');
  });

  test('inspector update command can explicitly clear a dependency', () {
    final current = GanttTask(
      id: 'task-a',
      title: 'Task A',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 2),
      dependsOn: 'task-b',
      revision: 'host-r8',
      projectId: 'project-1',
    );
    final predecessor = GanttTask(
      id: 'task-b',
      title: 'Task B',
      startDate: DateTime(2026, 11, 28),
      endDate: DateTime(2026, 11, 30),
      revision: 'host-r3',
      projectId: 'project-1',
    );
    final operation = const GanttScheduleCommandFactory().updateTask(
      currentTask: current,
      proposedTask: current.copyWith(clearDependency: true),
      schedule: [current, predecessor],
      idempotencyKey: 'clear-dependency-a',
      projectId: 'project-1',
    );

    final command = operation.command as GanttScheduleUpdateTask;
    expect(command.task.dependsOn, isNull);
    expect(command.expectedRevision, 'host-r8');
    expect(command.task.revision, 'host-r8');
    expect(command.idempotencyKey, 'clear-dependency-a');
  });

  test('inspector update rejects self, missing, and cyclic dependencies', () {
    final current = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final b = GanttTask(id: 'b', title: 'B', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), dependsOn: 'a');
    final factory = const GanttScheduleCommandFactory();
    for (final dependency in ['a', 'missing', 'b']) {
      expect(() => factory.updateTask(
        currentTask: current, proposedTask: current.copyWith(dependsOn: dependency),
        schedule: [current, b], idempotencyKey: 'edit-$dependency', projectId: null,
      ), throwsArgumentError);
    }
  });

  test('create operation rejects duplicate IDs and invalid progress', () {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 2), endDate: DateTime(2026, 12, 1));
    final factory = const GanttScheduleCommandFactory();
    expect(() => factory.createTask(task: task, schedule: [task], idempotencyKey: 'create-a', projectId: null), throwsArgumentError);
    expect(() => factory.createTask(task: task.copyWith(id: 'b', progress: double.nan), schedule: [], idempotencyKey: 'create-b', projectId: null), throwsArgumentError);
  });

  test('create operation normalizes dates and does not invent revision', () {
    final task = GanttTask(id: 'new', title: 'New task', startDate: DateTime(2026, 12, 1, 18), endDate: DateTime(2026, 12, 3, 9));
    final operation = const GanttScheduleCommandFactory().createTask(task: task, schedule: [], idempotencyKey: 'create-new', projectId: 'p');
    final command = operation.command as GanttScheduleCreateTask;
    expect(command.task.startDate, DateTime(2026, 12, 1));
    expect(command.task.endDate, DateTime(2026, 12, 3));
    expect(command.task.revision, isNull);
  });

  test('delete operation carries exact snapshot revision and scope', () {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r9');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'delete-a', projectId: 'p');
    final command = operation.command as GanttScheduleDeleteTask;
    expect(command.taskId, 'a');
    expect(command.expectedRevision, 'r9');
    expect(operation.projectId, 'p');
  });

  test('operation session retains exact operation after ambiguous failure', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'delete-a', projectId: 'p');
    final editor = _FailOnceScheduleEditor();
    final session = GanttScheduleOperationSession();
    final dispatcher = GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {});
    expect(await session.submit(operation: operation, dispatcher: dispatcher), GanttScheduleOperationOutcome.retryableFailure);
    expect(session.pendingOperation, same(operation));
    expect(session.canRetry, isTrue);
    expect(await session.retry(dispatcher), GanttScheduleOperationOutcome.succeeded);
    expect(editor.commands, hasLength(2));
    expect(identical(editor.commands[0], editor.commands[1]), isTrue);
    expect(editor.commands.map((command) => command.idempotencyKey), everyElement('delete-a'));
    expect(session.pendingOperation, isNull);
  });

  test('operation session clears stale operation after revision conflict', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'delete-a', projectId: 'p');
    final session = GanttScheduleOperationSession();
    final dispatcher = GanttScheduleCommandDispatcher(editor: _ConflictingScheduleEditor(), invalidateSnapshot: (_) {});
    expect(await session.submit(operation: operation, dispatcher: dispatcher), GanttScheduleOperationOutcome.revisionConflict);
    expect(session.pendingOperation, isNull);
    expect(session.canStart, isTrue);
  });

  test('operation session rejects a second logical operation while pending', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final first = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'delete-a', projectId: 'p');
    final second = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'delete-b', projectId: 'p');
    final session = GanttScheduleOperationSession();
    final editor = _BlockingScheduleEditor();
    final dispatcher = GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {});
    final firstAttempt = session.submit(operation: first, dispatcher: dispatcher);
    expect(session.inFlight, isTrue);
    expect(await session.submit(operation: second, dispatcher: dispatcher), GanttScheduleOperationOutcome.busy);
    editor.complete();
    expect(await firstAttempt, GanttScheduleOperationOutcome.succeeded);
    expect(editor.commands, hasLength(1));
  });
  test('journal is written before dispatch and retained for exact retry', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'journal-delete-a', projectId: 'p');
    final journal = _FakeOperationJournal();
    final editor = _FailOnceScheduleEditor();
    final session = GanttScheduleOperationSession();
    final coordinator = GanttScheduleOperationRecoveryCoordinator(
      journal: journal,
      reconciler: _FakeOperationReconciler(const GanttScheduleReconciliationResult(status: GanttScheduleReconciliationStatus.notCommitted)),
      session: session,
      dispatcher: GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {}),
    );

    expect(await coordinator.submit(operation), GanttScheduleOperationOutcome.retryableFailure);
    expect(journal.pending?.operation, same(operation));
    expect(await coordinator.retry(), GanttScheduleOperationOutcome.succeeded);
    expect(journal.pending, isNull);
    expect(editor.commands, hasLength(2));
    expect(identical(editor.commands[0], editor.commands[1]), isTrue);
  });

  test('journal write failure prevents dispatch and releases reservation', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'journal-failure-a', projectId: 'p');
    final editor = _FakeScheduleEditor();
    final session = GanttScheduleOperationSession();
    final coordinator = GanttScheduleOperationRecoveryCoordinator(
      journal: _FailingOperationJournal(),
      reconciler: _FakeOperationReconciler(const GanttScheduleReconciliationResult(status: GanttScheduleReconciliationStatus.notCommitted)),
      session: session,
      dispatcher: GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {}),
    );

    await expectLater(coordinator.submit(operation), throwsStateError);
    expect(editor.commands, isEmpty);
    expect(session.canStart, isTrue);
  });

  test('occupied journal blocks a second operation without overwriting it', () async {
    final firstTask = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final secondTask = GanttTask(id: 'b', title: 'B', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final existing = const GanttScheduleCommandFactory().deleteTask(task: firstTask, idempotencyKey: 'existing-delete-a', projectId: 'p');
    final attempted = const GanttScheduleCommandFactory().deleteTask(task: secondTask, idempotencyKey: 'new-delete-b', projectId: 'p');
    final journal = _FakeOperationJournal()..pending = GanttScheduleOperationJournalEntry(operation: existing);
    final editor = _FakeScheduleEditor();
    final session = GanttScheduleOperationSession();
    final coordinator = GanttScheduleOperationRecoveryCoordinator(
      journal: journal,
      reconciler: _FakeOperationReconciler(const GanttScheduleReconciliationResult(status: GanttScheduleReconciliationStatus.unknown)),
      session: session,
      dispatcher: GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {}),
    );

    await expectLater(coordinator.submit(attempted), throwsA(isA<GanttScheduleJournalOccupiedException>()));
    expect(journal.pending?.idempotencyKey, 'existing-delete-a');
    expect(editor.commands, isEmpty);
    expect(session.canStart, isTrue);
  });

  test('restart recovery reconciles and replays exact journaled operation', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'restart-delete-a', projectId: 'p');
    final journal = _FakeOperationJournal()..pending = GanttScheduleOperationJournalEntry(operation: operation);
    final editor = _FakeScheduleEditor();
    final session = GanttScheduleOperationSession();
    final coordinator = GanttScheduleOperationRecoveryCoordinator(
      journal: journal,
      reconciler: _FakeOperationReconciler(const GanttScheduleReconciliationResult(status: GanttScheduleReconciliationStatus.notCommitted)),
      session: session,
      dispatcher: GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {}),
    );

    expect(await coordinator.recover(), GanttScheduleRecoveryOutcome.replayed);
    expect(editor.commands, hasLength(1));
    expect(editor.commands.single, same((journal.lastWritten ?? GanttScheduleOperationJournalEntry(operation: operation)).operation.command));
    expect(journal.pending, isNull);
  });

  test('recovery clears already committed operation without replay', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'committed-delete-a', projectId: 'p');
    final journal = _FakeOperationJournal()..pending = GanttScheduleOperationJournalEntry(operation: operation);
    final editor = _FakeScheduleEditor();
    final coordinator = GanttScheduleOperationRecoveryCoordinator(
      journal: journal,
      reconciler: _FakeOperationReconciler(const GanttScheduleReconciliationResult(status: GanttScheduleReconciliationStatus.committed, commandResult: GanttScheduleCommandResult(revision: 'r2'))),
      session: GanttScheduleOperationSession(),
      dispatcher: GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {}),
    );

    expect(await coordinator.recover(), GanttScheduleRecoveryOutcome.alreadyCommitted);
    expect(journal.pending, isNull);
    expect(editor.commands, isEmpty);
  });

  test('unknown recovery outcome keeps journal and blocks unsafe replay', () async {
    final task = GanttTask(id: 'a', title: 'A', startDate: DateTime(2026, 12, 1), endDate: DateTime(2026, 12, 2), revision: 'r1');
    final operation = const GanttScheduleCommandFactory().deleteTask(task: task, idempotencyKey: 'unknown-delete-a', projectId: 'p');
    final journal = _FakeOperationJournal()..pending = GanttScheduleOperationJournalEntry(operation: operation);
    final editor = _FakeScheduleEditor();
    final coordinator = GanttScheduleOperationRecoveryCoordinator(
      journal: journal,
      reconciler: _FakeOperationReconciler(const GanttScheduleReconciliationResult(status: GanttScheduleReconciliationStatus.unknown)),
      session: GanttScheduleOperationSession(),
      dispatcher: GanttScheduleCommandDispatcher(editor: editor, invalidateSnapshot: (_) {}),
    );

    expect(await coordinator.recover(), GanttScheduleRecoveryOutcome.unknown);
    expect(journal.pending?.idempotencyKey, 'unknown-delete-a');
    expect(editor.commands, isEmpty);
  });

  test('command result exposes the authoritative host revision', () {
    const result = GanttScheduleCommandResult(revision: 'revision-9');

    expect(result.revision, 'revision-9');
  });

  test('activity reader is absent by default and fails explicitly', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(ganttScheduleActivityReaderProvider), isNull);
    await expectLater(
      container.read(ganttHostScheduleActivityProvider('project-activity').future),
      throwsA(isA<GanttScheduleActivityUnavailableException>()),
    );
  });


  test('host activity accepts newest-first bounded unique events', () async {
    final activities = [
      GanttScheduleActivity(
        eventId: 'evt-new',
        kind: GanttScheduleActivityKind.taskUpdated,
        summary: 'Task updated',
        occurredAt: DateTime.utc(2026, 12, 15, 10),
      ),
      GanttScheduleActivity(
        eventId: 'evt-old',
        kind: GanttScheduleActivityKind.taskCreated,
        summary: 'Task created',
        occurredAt: DateTime.utc(2026, 12, 15, 9),
      ),
    ];
    final container = ProviderContainer(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(
          _FakeScheduleActivityReader(activities),
        ),
      ],
    );
    addTearDown(container.dispose);

    final snapshot = await container.read(
      ganttHostScheduleActivityProvider('project-activity').future,
    );
    expect(snapshot.map((event) => event.eventId),
        ['evt-new', 'evt-old']);
  });

  test('host activity rejects duplicate event IDs', () async {
    final same = _activity('evt-duplicate', DateTime.utc(2026, 12, 15, 10));
    await _expectInvalidActivityResponse([same, same], 'duplicate event ID');
  });

  test('host activity rejects blank event IDs and summaries', () async {
    await _expectInvalidActivityResponse([
      _activity('  ', DateTime.utc(2026, 12, 15, 10)),
    ], 'event IDs must not be blank');
    await _expectInvalidActivityResponse([
      _activity('evt-no-summary', DateTime.utc(2026, 12, 15, 10), summary: '  '),
    ], 'blank summary');
  });

  test('host activity rejects events not ordered newest-first', () async {
    await _expectInvalidActivityResponse([
      _activity('evt-new', DateTime.utc(2026, 12, 15, 9)),
      _activity('evt-old', DateTime.utc(2026, 12, 15, 10)),
    ], 'newest-first');
  });

  test('host activity rejects responses larger than requested limit', () async {
    final activities = List.generate(
      21,
      (index) => _activity(
        'evt-$index',
        DateTime.utc(2026, 12, 15).subtract(Duration(minutes: index)),
      ),
    );
    await _expectInvalidActivityResponse(activities, 'exceeds the requested limit');
  });

  test('host activity snapshot is scoped and immutable', () async {
    final expected = <GanttScheduleActivity>[
      GanttScheduleActivity(
        eventId: 'evt-42',
        kind: GanttScheduleActivityKind.scheduleChanged,
        summary: 'Schedule updated',
        occurredAt: DateTime.utc(2026, 12, 15, 8),
        taskId: 'task-9',
        taskTitle: 'Foundation',
        actorLabel: 'Project manager',
      ),
    ];
    final reader = _FakeScheduleActivityReader(expected);
    final container = ProviderContainer(
      overrides: [ganttScheduleActivityReaderProvider.overrideWithValue(reader)],
    );
    addTearDown(container.dispose);

    final snapshot = await container.read(
      ganttHostScheduleActivityProvider('project-activity').future,
    );

    expect(reader.requestedProjectId, 'project-activity');
    expect(reader.requestedLimit, 20);
    expect(snapshot.single.eventId, 'evt-42');
    expect(snapshot.single.actorLabel, 'Project manager');
    expect(() => snapshot.add(expected.single), throwsUnsupportedError);
  });
}



Future<void> _expectInvalidActivityResponse(
  List<GanttScheduleActivity> activities,
  String reason,
) async {
  final container = ProviderContainer(
    overrides: [
      ganttScheduleActivityReaderProvider.overrideWithValue(
        _FakeScheduleActivityReader(activities),
      ),
    ],
  );
  addTearDown(container.dispose);

  await expectLater(
    container.read(ganttHostScheduleActivityProvider('project-invalid').future),
    throwsA(
      isA<GanttScheduleActivityContractException>().having(
        (error) => error.reason,
        'reason',
        contains(reason),
      ),
    ),
  );
}

GanttScheduleActivity _activity(
  String eventId,
  DateTime occurredAt, {
  String summary = 'Schedule changed',
}) => GanttScheduleActivity(
  eventId: eventId,
  kind: GanttScheduleActivityKind.scheduleChanged,
  summary: summary,
  occurredAt: occurredAt,
);


class _FakeScheduleActivityReader implements GanttScheduleActivityReader {
  _FakeScheduleActivityReader(this.activities);

  final List<GanttScheduleActivity> activities;
  String? requestedProjectId;
  int? requestedLimit;

  @override
  Future<List<GanttScheduleActivity>> readActivities({
    String? projectId,
    String? taskId,
    int limit = 20,
  }) async {
    requestedProjectId = projectId;
    requestedLimit = limit;
    return activities;
  }
}

class _FakeScheduleReader implements GanttScheduleReader {
  _FakeScheduleReader(this.tasks);

  final List<GanttTask> tasks;
  String? requestedProjectId;

  @override
  Future<List<GanttTask>> readTasks({String? projectId}) async {
    requestedProjectId = projectId;
    return tasks;
  }
}


class _FakeScheduleEditor implements GanttScheduleEditor {
  final commands = <GanttScheduleCommand>[];

  @override
  Future<GanttScheduleCommandResult> execute(
    GanttScheduleCommand command,
  ) async {
    commands.add(command);
    return const GanttScheduleCommandResult(revision: 'rev-3');
  }
}

class _FailingScheduleEditor implements GanttScheduleEditor {
  @override
  Future<GanttScheduleCommandResult> execute(
    GanttScheduleCommand command,
  ) async {
    throw StateError('revision conflict');
  }
}


class _ConflictingScheduleEditor implements GanttScheduleEditor {
  @override
  Future<GanttScheduleCommandResult> execute(
    GanttScheduleCommand command,
  ) async {
    throw const GanttScheduleRevisionConflictException();
  }
}

class _FailOnceScheduleEditor implements GanttScheduleEditor {
  final commands = <GanttScheduleCommand>[];
  var _failed = false;
  @override
  Future<GanttScheduleCommandResult> execute(GanttScheduleCommand command) async {
    commands.add(command);
    if (!_failed) { _failed = true; throw StateError('ambiguous transport failure'); }
    return const GanttScheduleCommandResult(revision: 'r2');
  }
}

class _BlockingScheduleEditor implements GanttScheduleEditor {
  final commands = <GanttScheduleCommand>[];
  final _completer = Completer<GanttScheduleCommandResult>();
  void complete() => _completer.complete(const GanttScheduleCommandResult(revision: 'r2'));
  @override
  Future<GanttScheduleCommandResult> execute(GanttScheduleCommand command) {
    commands.add(command);
    return _completer.future;
  }
}

class _FakeOperationJournal implements GanttScheduleOperationJournal {
  GanttScheduleOperationJournalEntry? pending;
  GanttScheduleOperationJournalEntry? lastWritten;

  @override
  Future<GanttScheduleOperationJournalEntry?> readPending() async => pending;

  @override
  Future<bool> tryWritePending(GanttScheduleOperationJournalEntry entry) async {
    if (pending != null) return false;
    lastWritten = entry;
    pending = entry;
    return true;
  }

  @override
  Future<void> clearPending(String idempotencyKey) async {
    if (pending?.idempotencyKey == idempotencyKey) pending = null;
  }
}

class _FakeOperationReconciler implements GanttScheduleOperationReconciler {
  const _FakeOperationReconciler(this.result);

  final GanttScheduleReconciliationResult result;

  @override
  Future<GanttScheduleReconciliationResult> reconcile(
    GanttScheduleCommandOperation operation,
  ) async => result;
}

class _FailingOperationJournal implements GanttScheduleOperationJournal {
  @override
  Future<GanttScheduleOperationJournalEntry?> readPending() async => null;

  @override
  Future<bool> tryWritePending(GanttScheduleOperationJournalEntry entry) async {
    throw StateError('journal unavailable');
  }

  @override
  Future<void> clearPending(String idempotencyKey) async {}
}
