# Gantt workspace state isolation M19

## Problem

The chart and dashboard already read authoritative host schedule snapshots,
but both imported `gantt_dashboard.dart`. That barrel re-exported
`gantt_timeline_state.dart`, which combined ephemeral workspace state with a
local mutable `TasksNotifier` and local undo/edit history. This made a
presentation-only dependency look like a schedule-state dependency and kept
the legacy mechanism on the active screen import path.

## Change

- Extracted date range, selected task, search query, zoom, and view mode into
  `gantt_workspace_state.dart`.
- Moved the edit activity presentation value types into that workspace-state
  library so active screens do not need the local task store to render them.
- Updated chart and dashboard screens to import workspace state directly.
- Updated the filter provider to depend on the public Gantt model barrel and
  workspace state, not the old mixed barrel.
- Moved task-derived legacy providers into
  `gantt_legacy_task_state_adapter.dart`.
- Kept `gantt_dashboard.dart` as a compatibility facade that exports the
  old task store, workspace state, and quarantined legacy adapter.

## Ownership after M19

| Concern | Owner |
| --- | --- |
| Authoritative task data | Host `GanttScheduleReader` snapshot |
| Durable schedule writes | Host `GanttScheduleEditor` and recovery ports |
| Search, selection, viewport, zoom, view mode | Gantt presentation state |
| Local `TasksNotifier` and undo history | Legacy compatibility only |
| Task filtering and presentation projection | Gantt UI services |

The legacy adapter is not a source of truth and must not be used by new
screens. It remains temporarily because a complete repository-wide consumer
graph could not be proven from the available code-search results. Deleting it
now would risk breaking consumers that have not yet been traced.

## Validation

- Source-level inspection confirms chart and dashboard imports now point
  directly at `gantt_workspace_state.dart`.
- The legacy providers are isolated in a separate adapter library.
- A provider-level regression test covers presentation defaults and confirms
  the compatibility adapter starts empty.
- Flutter formatting, analysis, and tests have not been executed in this
  environment. CI and a full local consumer search remain required.

## Follow-up

M20 should inventory all imports of `gantt_dashboard.dart`,
`gantt_timeline_state.dart`, and `gantt_legacy_task_state_adapter.dart`,
migrate confirmed consumers to host snapshots or workspace state, and only
then remove local mutation and undo mechanisms.
