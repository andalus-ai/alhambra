# KY Gantt chart host snapshot M8

## Status

Implemented on the full chart route. The portfolio dashboard host-snapshot migration is a separate M7 change (PR #268). This milestone deliberately makes the chart and inspector read-only for schedule fields until all edits can be dispatched as durable host commands.

## Changes

- The full chart route reads `ganttHostScheduleSnapshotProvider(projectId)` using the selected project scope.
- Loading, missing-reader, and host-error states are explicit; the error state supports retry.
- Timeline filtering and tree copies preserve opaque host task revisions.
- Search, project/status filters, branch focus, selection, navigation, and viewport remain presentation state.
- Drag-to-reschedule callbacks and local schedule validation hooks are not wired from the chart route.
- Inspector task-field mutation and local undo callbacks are absent.
- The route no longer reads `TasksNotifier`, `operationalGanttTasksProvider`, or the local task-title provider for its schedule.
- Initial task focus is resolved after the host snapshot is available.

## Safety and ownership

- The host reader must enforce tenant, workspace, and principal scope.
- Gantt does not infer permissions from visible controls.
- No edit is claimed as persisted unless the host editor accepts a typed command.
- Revisions are opaque and host-owned; filtering must preserve them unchanged.
- Local undo is not a valid substitute for a durable compensating command.

## Remaining work

- M9 should introduce stable operation identity for UI-originated commands and connect date-range and inspector edits through `ganttScheduleCommandDispatcherProvider`.
- Re-enable only those edit affordances whose command mapping, revision preconditions, retry semantics, and host permission checks are implemented.
- Remove `TasksNotifier` and related legacy edit/history providers only after a package-wide consumer audit.
- Add screen/widget coverage for loading, unavailable, error/retry, populated snapshots, and read-only mutation affordances.

## Validation

- Added a unit test proving timeline filtering preserves the host revision.
- Added a test proving the inspector exposes no local-only mutation or undo callbacks.
- Flutter format, analyze, and package/widget tests have not been run in this environment. CI evidence is required before merge.
