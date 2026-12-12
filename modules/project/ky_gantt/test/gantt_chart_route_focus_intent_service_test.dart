import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/gantt/services/gantt_chart_route_focus_intent_service.dart';
import 'package:ky_gantt/ky_gantt.dart';

void main() {
  const service = GanttChartRouteFocusIntentService();

  group('project route focus', () {
    test('accepts only project ids supplied by the host', () {
      final result = service.projectFocusFor(
        projectId: ' project-1 ',
        availableProjectIds: const ['project-1', 'project-2'],
      );

      expect(result.projectId, 'project-1');
      expect(result.shouldResolveTaskSelection, isTrue);
    });

    test('ignores a project id that is not in the host project summaries', () {
      final result = service.projectFocusFor(
        projectId: 'unknown-project',
        availableProjectIds: const ['project-1'],
      );

      expect(result.projectId, isNull);
      expect(result.shouldResolveTaskSelection, isFalse);
    });

    test('still resolves a task-only route when project id is absent', () {
      final result = service.projectFocusFor(
        projectId: null,
        availableProjectIds: const [],
      );

      expect(result.projectId, isNull);
      expect(result.shouldResolveTaskSelection, isTrue);
    });
  });

  test('task route focus can select a nested task', () {
    final parent = GanttTask(
      id: 'parent',
      title: 'Parent',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 5),
      subtasks: [
        GanttTask(
          id: 'child',
          title: 'Child',
          startDate: DateTime(2026, 12, 2),
          endDate: DateTime(2026, 12, 3),
        ),
      ],
    );

    final result = service.taskSelectionFor(
      taskId: ' child ',
      visibleTasks: [parent],
    );

    expect(result.selectedTaskId, 'child');
  });
}
