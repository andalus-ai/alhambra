import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

import '../lib/gantt/states/gantt_filter_provider.dart';
import '../lib/gantt/services/gantt_task_inspector_action_service.dart';

void main() {
  group('GanttTask', () {
    final start = DateTime(2026, 12, 1);
    final end = DateTime(2026, 12, 5);

    test('provides stable defaults and identifies milestones', () {
      final task = GanttTask(
        id: 'task-1',
        title: 'Planning',
        startDate: start,
        endDate: end,
      );

      expect(task.progress, 0);
      expect(task.kind, GanttTaskKind.task);
      expect(task.isMilestone, isFalse);
      expect(task.subtasks, isEmpty);
      expect(task.color, Colors.blue);

      final milestone = task.copyWith(
        kind: GanttTaskKind.milestone,
        startDate: start,
        endDate: start,
      );
      expect(milestone.isMilestone, isTrue);
    });

    test('copyWith preserves fields not explicitly changed', () {
      final task = GanttTask(
        id: 'task-1',
        title: 'Planning',
        startDate: start,
        endDate: end,
        progress: 0.4,
        color: Colors.teal,
        dependsOn: 'task-0',
        projectId: 'project-1',
      );

      final updated = task.copyWith(title: 'Updated planning');

      expect(updated.id, task.id);
      expect(updated.title, 'Updated planning');
      expect(updated.startDate, start);
      expect(updated.endDate, end);
      expect(updated.progress, 0.4);
      expect(updated.color, Colors.teal);
      expect(updated.dependsOn, 'task-0');
      expect(updated.projectId, 'project-1');
    });
  });

  group('host schedule snapshot filtering', () {
    test('preserves opaque host revisions through filtered task copies', () {
      final task = GanttTask(
        id: 'task-1',
        title: 'Planning',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 5),
        revision: 'host-revision-17',
      );

      final visible = filterGanttTasks(
        tasks: [task],
        dependencyTasks: [task],
        query: 'plan',
      );

      expect(visible, hasLength(1));
      expect(visible.single.revision, 'host-revision-17');
    });
  });

  group('host-backed inspector actions', () {
    test('does not expose local-only schedule mutation or undo callbacks', () {
      final actions = const GanttTaskInspectorActionService().actionsFor(
        onClearSelection: () {},
        onFocusBranch: () {},
        onTaskSelected: (_) {},
      );

      expect(actions.onTaskKindChanged, isNull);
      expect(actions.onStartDateChanged, isNull);
      expect(actions.onEndDateChanged, isNull);
      expect(actions.onMilestoneDateChanged, isNull);
      expect(actions.onDependencyChanged, isNull);
      expect(actions.onProgressChanged, isNull);
      expect(actions.onUndoLastEdit, isNull);
    });
  });

  group('KyGanttTaskDateRangeValidation', () {
    test('exposes valid, warning, and blocking outcomes', () {
      const valid = KyGanttTaskDateRangeValidation.valid();
      const warning = KyGanttTaskDateRangeValidation.warning('Review needed');
      const blocked = KyGanttTaskDateRangeValidation.blocked('Overlap');

      expect(valid.isValid, isTrue);
      expect(valid.isBlocking, isFalse);
      expect(warning.isWarning, isTrue);
      expect(warning.message, 'Review needed');
      expect(blocked.isBlocking, isTrue);
      expect(blocked.message, 'Overlap');
    });
  });
}
