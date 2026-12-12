import 'package:flutter/foundation.dart';

import '../gantt_dashboard.dart' as gantt;

import '../widgets/gantt_task_inspector_actions.dart';

/// Builds inspector actions; edit callbacks are supplied only by a host-backed command flow.
///
class GanttTaskInspectorActionService {
  const GanttTaskInspectorActionService();

  GanttTaskInspectorActions actionsFor({
    required VoidCallback onClearSelection,
    required VoidCallback onFocusBranch,
    required ValueChanged<String> onTaskSelected,
    VoidCallback? onPreviousTask,
    VoidCallback? onNextTask,
    VoidCallback? onOpenProject,
    VoidCallback? onDeleteTask,
    ValueChanged<gantt.GanttTaskKind>? onTaskKindChanged,
    ValueChanged<DateTime>? onStartDateChanged,
    ValueChanged<DateTime>? onEndDateChanged,
    ValueChanged<DateTime>? onMilestoneDateChanged,
    ValueChanged<String?>? onDependencyChanged,
    ValueChanged<double>? onProgressChanged,
  }) {
    return GanttTaskInspectorActions(
      onDismiss: onClearSelection,
      onClearSelection: onClearSelection,
      onPreviousTask: onPreviousTask,
      onNextTask: onNextTask,
      onFocusBranch: onFocusBranch,
      onRecentEditSelected: null,
      onTaskSelected: onTaskSelected,
      onOpenProject: onOpenProject,
      onDeleteTask: onDeleteTask,
      onTaskKindChanged: onTaskKindChanged,
      onStartDateChanged: onStartDateChanged,
      onEndDateChanged: onEndDateChanged,
      onMilestoneDateChanged: onMilestoneDateChanged,
      onDependencyChanged: onDependencyChanged,
      onProgressChanged: onProgressChanged,
    );
  }
}
