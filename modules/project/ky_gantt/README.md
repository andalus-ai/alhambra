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

## Important remaining boundary

The host snapshot provider is available, but chart/dashboard screens still consume the legacy in-memory task state. The reader/editor ports are not yet wired into every legacy timeline mutation path. The existing `TasksNotifier` still provides local in-memory interaction behavior (including undo) and is not a durable production repository. A host must not assume edits are saved merely because the chart state changed. Complete host reader/editor orchestration, read-only enforcement, and adapter lifecycle are the next integration gate.

The package also needs a complete dependency/import audit and execution in the repository's real Flutter workspace before it can be called independently buildable or plugin-ready.

See [M0 boundary](../../../Docs/GANTT_PLUGIN_BOUNDARY_M0.md), [M1 public API](../../../Docs/GANTT_PUBLIC_API_M1.md), [M2 legacy mechanism removal](../../../Docs/GANTT_HOST_DECOUPLING_M2.md), and [M5 host snapshot lifecycle](../../../Docs/GANTT_HOST_SNAPSHOT_LIFECYCLE_M5.md).

## Development

Run `dart format`, `flutter analyze`, and `flutter test` from the package in its resolved workspace. Do not report checks as passing unless they have actually run.
