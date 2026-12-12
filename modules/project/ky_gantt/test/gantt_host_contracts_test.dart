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

  test('command result exposes the authoritative host revision', () {
    const result = GanttScheduleCommandResult(revision: 'revision-9');

    expect(result.revision, 'revision-9');
  });
}
