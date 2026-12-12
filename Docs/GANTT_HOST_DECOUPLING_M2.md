# KY Gantt legacy mechanism removal — M2

## Removed from Gantt screens and default adapters

- Removed the generated/sample task seed from `TasksNotifier`; the default task list is now empty.
- Replaced the direct project portfolio provider dependency with `GanttProjectSummary` and `ganttProjectSummariesProvider`.
- Replaced direct `go_router` route calls with the `GanttHostNavigation` callback contract.
- Replaced dashboard dependencies on `kaysir` action, content-panel, and text-cluster widgets with Flutter Material components.
- Removed the `kaysir` local database implementation and its hard-coded encryption password from the preference repository.
- Added host-overridable preference snapshot storage, with an in-memory default for preview/test use.
- Added `GanttScheduleReader` and `GanttScheduleEditor` contracts. Date-range commands carry an expected revision and idempotency key.

## Intentional limits

This milestone removes several direct application dependencies but does not yet complete the schedule data path. The existing `TasksNotifier` still mutates a local in-memory list for timeline interactions and undo. It is not durable storage, and the new reader/editor ports are not yet wired through every interaction. Hosts must not interpret a local state update as a persisted schedule mutation.

The dashboard and chart can now receive project labels and navigation through host providers. The embedding host is responsible for overriding those providers and supplying secure tenant-scoped persistence and authorization.

## Next integration gates

1. Wire the reader port into loading, refresh, empty, and error states.
2. Wire the editor port into date changes and all other task edits; enforce read-only mode when no editor/permission is supplied.
3. Ensure revision conflict and idempotency responses are represented in UI feedback.
4. Audit all package imports and pubspec direct dependencies against actual source.
5. Move sample/demo schedules into fixtures and examples.
6. Add host adapter and widget tests; run formatter, analyzer, and Flutter tests in the real workspace.
7. Only then proceed to compiled plugin contribution and lifecycle integration.

## Validation

Focused contract tests were added for host provider defaults and edit metadata. No Flutter test or analyzer execution is claimed in this change because no Dart/Flutter runtime is available through the repository interface.
