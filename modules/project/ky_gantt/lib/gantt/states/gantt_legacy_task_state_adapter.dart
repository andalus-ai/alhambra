/// Compatibility-only providers backed by the retired local task store.
///
/// New screens must read the host schedule snapshot and must not depend on
/// this library. These providers remain temporarily for older in-package
/// consumers while migration is completed.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_gantt/ky_gantt.dart' as gantt;

import 'gantt_filter_provider.dart';
import 'gantt_legacy_task_store.dart';
import 'gantt_workspace_state.dart';

final ganttVisibleBranchTaskIdsProvider = Provider<Set<String>>((ref) {
  return ganttBranchTaskIds(ref.watch(operationalGanttTasksProvider));
});

final operationalGanttTasksProvider = Provider<List<gantt.GanttTask>>((ref) {
  final tasks = ref.watch(tasksProvider);
  return filterGanttTasks(
    tasks: tasks,
    dependencyTasks: tasks,
    query: ref.watch(searchQueryProvider),
    projectId: ref.watch(ganttProjectFilterProvider),
    branchFocusTaskId: ref.watch(ganttBranchFocusTaskIdProvider),
    statusFilter: ref.watch(ganttTaskStatusFilterProvider),
    viewPreset: ref.watch(ganttTimelineViewProvider),
  );
});

final selectedOperationalGanttTaskProvider = Provider<gantt.GanttTask?>((ref) {
  final selectedTaskId = ref.watch(selectedTaskProvider);
  if (selectedTaskId == null) return null;
  return findGanttTaskById(
    flattenGanttTaskTree(ref.watch(operationalGanttTasksProvider)),
    selectedTaskId,
  );
});

final ganttTaskTitlesByIdProvider = Provider<Map<String, String>>((ref) {
  return {
    for (final task in flattenGanttTaskTree(ref.watch(tasksProvider)))
      task.id: task.title,
  };
});
