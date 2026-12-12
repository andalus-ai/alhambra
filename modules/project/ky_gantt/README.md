# KY Gantt

KY Gantt provides schedule visualization and task-timeline interactions for Alhambra hosts.

## Public API

Import `package:ky_gantt/ky_gantt.dart` for:

- `GanttTask`, `GanttTaskKind`, and `KyGanttTaskDateRangeValidation` — presentation/schedule snapshot contracts.
- `GanttProjectSummary` — minimal project labels; not a project aggregate.
- `GanttScheduleReader` and `GanttScheduleEditor` — host-owned schedule ports.
- `GanttScheduleCommand` and typed create/update/delete commands — durable host write envelopes with idempotency and revision metadata.
- `ganttHostScheduleSnapshotProvider` — asynchronous, project-scoped immutable host snapshots; missing host readers are explicit errors.
- `ganttScheduleCommandDispatcherProvider` — executes host-owned schedule commands and invalidates the affected snapshot after success or failure.
- `GanttHostNavigation` and its provider — route-independent host callbacks.

## Ownership

- Gantt owns timeline visualization, viewport, filters, selection, task-bar presentation, dependency visualization, and edit intent.
- The host owns project/task aggregates, tenant scope, authorization, persistence, durable mutations, project labels, and navigation.
- Gantt UI visibility and capability declarations are not authorization.
- `GanttTask.revision` is opaque host metadata and must be preserved; Gantt never creates revisions.

## M2 legacy-mechanism removal

- Removed seeded demo tasks from the default timeline state. The default schedule is empty; hosts must supply real schedule data.
- Replaced direct project portfolio provider access with the host-owned `ganttProjectSummariesProvider`.
- Replaced direct `go_router` navigation with `GanttHostNavigation` callbacks.
- Replaced the dashboard's product-specific `kaysir` widgets with Flutter Material presentation.
- Removed the hard-coded `kaysir` local database adapter and encryption password. Preference persistence is now a host-overridable store; the default is in-memory.

## Host-backed screen behavior

The full chart route now reads immutable host snapshots and renders explicit loading and unavailable/error states scoped by the selected project. Timeline filters preserve opaque host revisions. The portfolio dashboard migration is tracked separately in M7 PR #268 and is not included in this change.

The chart and inspector are intentionally read-only for schedule fields in this milestone. Drag-to-reschedule, task field edits, local undo, and recent-edit history are not presented as durable operations. The host command dispatcher exists, but M8 does not yet bind every interaction to it. The legacy `TasksNotifier` implementation remains in the package for migration compatibility; it is not the chart/dashboard source of truth.

A host must provide a tenant- and principal-scoped `GanttScheduleReader`. The host remains responsible for authorization and query bounds. The next milestone should add a safe host command adapter and stable operation identity before re-enabling edits.

The package still requires full Flutter CI execution and a broader dependency/import audit before it can be called independently buildable or plugin-ready.

See [M0 boundary](../../../Docs/GANTT_PLUGIN_BOUNDARY_M0.md), [M1 public API](../../../Docs/GANTT_PUBLIC_API_M1.md), [M2 legacy mechanism removal](../../../Docs/GANTT_HOST_DECOUPLING_M2.md), [M5 host snapshot lifecycle](../../../Docs/GANTT_HOST_SNAPSHOT_LIFECYCLE_M5.md), [M6 command dispatch](../../../Docs/GANTT_HOST_COMMAND_DISPATCH_M6.md), and [M7 dashboard migration](../../../Docs/GANTT_DASHBOARD_HOST_SNAPSHOT_M7.md).

## Development

Run `dart format`, `flutter analyze`, and `flutter test` from the package in its resolved workspace. Do not report checks as passing unless they have actually run.
