# KY Gantt host activity UI migration M24

## Outcome

Adds `GanttScheduleActivityPanel`, a public, project-scoped presentation for the host-owned `GanttScheduleActivity` read model. It consumes `ganttHostScheduleActivityProvider(projectId)` only; it never reads or merges the compatibility-only `GanttTaskEditActivity` local edit list.

## UI states

- Loading is explicit.
- Missing host reader is distinguished from a valid empty feed.
- Other read failures are visible and retryable.
- Empty host results show “No schedule activity yet”.
- Activity rows use the host event ID as their stable widget key.
- Task selection is offered only when the host disclosed a task ID and the caller supplied a selection callback.

## Integration boundary

The panel is exported from `ky_gantt_ui.dart` for host composition. It is intentionally project-scoped and is not inserted into the portfolio dashboard's host-wide (`projectId == null`) query. Hosts should place it in a project context where the same tenant/workspace/principal scope as the schedule is active.

The existing `GanttTaskActivityStrip` remains a compatibility widget for callers that explicitly supply local edit records. It must not be used as audit history or as a fallback when the host activity reader is absent. No storage, retention, pagination, or realtime subscription implementation is added here.

## Verification

Widget tests cover missing-reader, populated, stable event-key, task-selection, and empty-feed states. Run `dart format`, `flutter analyze`, and `flutter test` in the resolved Flutter workspace before merge; these checks have not been run by this change authoring workflow.
