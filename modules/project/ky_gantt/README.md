# KY Gantt

KY Gantt provides task schedule value types and a Flutter Gantt timeline experience for project planning.

## Public API

Import `package:ky_gantt/ky_gantt.dart` for the stable value types:

- `GanttTask` and `GanttTaskKind` — immutable schedule item data, including nested subtasks, predecessor ID, project ID, progress, and milestone representation.
- `KyGanttTaskDateRangeValidation` — valid, warning, and blocking outcomes for proposed date changes.
- `KyGanttTaskAvatar` — presentation-only identity marker.

The `gantt/gantt_dashboard.dart` compatibility barrel continues to export the task types and the existing timeline state API. New host integrations should depend on the narrow public value types rather than application providers.

## Ownership

- Gantt owns schedule visualization, timeline interaction, task-bar presentation, filters, viewport, selection, and dependency visualization.
- The host/project-management module owns project/task persistence, tenant scope, authorization, routing, project portfolio queries, and durable schedule mutation.
- Gantt's UI and capability declarations are not authorization.

## Current extraction status

The public Calculator scaffold has been removed and replaced with the schedule value types. The remaining screen implementation is still coupled to application-owned project providers, go_router, and the `kaysir` widget/storage packages. These are transitional host dependencies and must be moved behind host adapters before this package is independently buildable or registerable as an Alhambra plugin.

See [Gantt plugin boundary M0](../../../Docs/GANTT_PLUGIN_BOUNDARY_M0.md) and [Gantt public API M1](../../../Docs/GANTT_PUBLIC_API_M1.md) for ownership and migration details.

## Development

Run `flutter test` and `flutter analyze` from this package after the host-only dependencies have been extracted and the package is resolved in the repository workspace.
