# KY Gantt public API recovery — M1

## Changes

- Replaced the generated `Calculator` public library with intentional Gantt value-type exports.
- Restored the missing `GanttTask` and `GanttTaskKind` contract used by the existing timeline state, dashboard, filters, inspectors, and scheduling services.
- Added `KyGanttTaskDateRangeValidation` with valid, warning, and blocking outcomes expected by the schedule guard UI.
- Added `KyGanttTaskAvatar` as a presentation-only identity marker.
- Replaced the generated Calculator test with value-type and validation-outcome tests.
- Updated package metadata and declared the Riverpod dependency used by its state layer.

## Contract decisions

- `GanttTask` is a presentation/schedule snapshot, not a persistence entity or project aggregate.
- IDs are stable host-provided identifiers. `dependsOn` represents the currently supported single-predecessor UI contract; it is not a complete dependency graph model.
- Progress is a fraction in the range 0..1.
- Milestones are represented by `GanttTaskKind.milestone`; callers should supply a single calendar date for both endpoints.
- Date values are calendar dates for schedule presentation. The host must normalize time zones and project calendars before constructing/updating snapshots.
- The public value types do not perform persistence, tenant checks, authorization, or durable mutations.

## Remaining dependency work

The Gantt implementation still imports application-specific `kaysir` widgets/storage and `go_router` in screen and data-adapter files. Those dependencies are not appropriate for the reusable plugin boundary and are intentionally not added as guessed package versions or fabricated path dependencies. M2 must extract the host screen/navigation/storage adapters and leave the reusable Gantt presentation package with declared, resolvable dependencies only.

The current repository interface does not provide a Dart/Flutter execution environment. Analyzer and test results are therefore not claimed by this change. Run package checks after M2 removes the unresolved host imports and the package is wired into the workspace's actual dependency resolution.

## Follow-up

1. M2: isolate application providers, routes, kaysir widgets, and local database storage behind host adapters.
2. M3: compose a compiled Gantt contribution using the existing Alhambra plugin API/runtime.
3. M4: consolidate scheduling algorithms and add full host integration, lifecycle, CI, and release evidence.
