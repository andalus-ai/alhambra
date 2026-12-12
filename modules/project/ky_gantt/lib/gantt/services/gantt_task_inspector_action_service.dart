import 'package:flutter/foundation.dart';

import '../widgets/gantt_task_inspector_actions.dart';

/// Builds navigation-only inspector actions while schedule writes are host-only.
///
/// The inspector remains useful for selection and navigation, but edit
/// callbacks are deliberately absent until they can dispatch durable host
/// commands with stable idempotency keys and observed revisions.
class GanttTaskInspectorActionService {
  const GanttTaskInspectorActionService();

  GanttTaskInspectorActions actionsFor({
    required VoidCallback onClearSelection,
    required VoidCallback onFocusBranch,
    required ValueChanged<String> onTaskSelected,
    VoidCallback? onPreviousTask,
    VoidCallback? onNextTask,
    VoidCallback? onOpenProject,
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
      onTaskKindChanged: onTaskKindChanged,
      onStartDateChanged: onStartDateChanged,
      onEndDateChanged: onEndDateChanged,
      onMilestoneDateChanged: onMilestoneDateChanged,
      onDependencyChanged: onDependencyChanged,
      onProgressChanged: onProgressChanged,
    );
  }
}
