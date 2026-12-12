# KY Gantt

A Flutter Gantt scheduling experience for project planning. The current
implementation contains the chart workspace, dashboard, task inspection,
timeline navigation, dependency insights, schedule health, baseline variance,
and workspace display preferences.

> **Status:** extracted package boundary is incomplete. The package currently
> has a placeholder public library while the implementation under
> `lib/gantt/` still imports application-owned project state, routing, and
> the `kaysir` UI package. Do not treat it as an independently reusable plugin
> until the M1/M2 extraction gates below are met.

## Intended package boundary

- Gantt owns schedule visualization and interaction: timeline geometry,
  task-bar presentation, viewport, filters, selection, dependency visualization,
  baseline comparison, and schedule-edit intent.
- The host owns project/task persistence, authorization, tenant scope,
  routing, project portfolio queries, and durable schedule mutation.
- Shared UI primitives are injected or consumed through a deliberate Alhambra
  UI dependency; Gantt must not require a product-specific widget package.
- The package must remain opt-in and must not be imported by Alhambra core,
  plugin API, plugin runtime, or the neutral UI foundation.

## Current implementation map

- `lib/gantt/screens/`: full chart and dashboard screens.
- `lib/gantt/widgets/`: chart controls, timeline layers, task inspector,
  dependency and schedule panels.
- `lib/gantt/services/`: presentation, focus, dependency, schedule health,
  date validation, and interaction-intent logic.
- `lib/gantt/states/`: Riverpod-backed chart state and preferences.
- `lib/gantt/data/`: workspace preference persistence boundary.

These are inventory groupings, not yet stable public subpackages.

## Integration target

The application composes a compiled Gantt plugin/contribution and supplies
host-owned ports for reading schedules, persisting edits, loading project
context, and authorization decisions. Gantt UI visibility and capability
registration are never authorization.

## Development

Follow the repository [AGENTS.md](../../../AGENTS.md) and this package's
[AGENTS.md](AGENTS.md). Until the package dependency graph and public API are
repaired, run package checks only after confirming all imports resolve in the
complete workspace.

## Extraction gates

1. Restore a real public API; remove the placeholder calculator export.
2. Make the package manifest declare every direct dependency and remove
   product-only dependencies from the reusable core.
3. Replace direct project-provider and router access with host-injected
   schedule/read/write ports and navigation callbacks.
4. Separate domain-neutral scheduling contracts from Flutter presentation.
5. Add tests for schedule math, dependency validation, date edits, state
   persistence, widget behavior, and plugin activation/deactivation.
6. Provide a minimal host example that composes the Gantt contribution without
   importing the transitional application.
