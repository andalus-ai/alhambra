# KY Gantt plugin-host integration M17

## Purpose

The plugin host starter now demonstrates KY Gantt as an optional compiled
feature plugin. Gantt uses the existing Alhambra plugin API, runtime, lifecycle,
view registry, navigation registry, and host shell projection. No Gantt-specific
plugin manager, registry, manifest, or lifecycle is introduced.

## Composition

- `examples/plugin_host_starter/lib/gantt_plugin.dart` implements
  `AlhambraPlugin`.
- The host constructs `GanttPlugin` and includes it in the existing
  `PluginHostLifecycle.compiledPlugins` map and discovered plugin list.
- Activation registers a chart view, dashboard view, navigation group, and
  Home/Admin/Workspace navigation contributions.
- Each contributed view creates a local `ProviderScope` with host overrides
  for `ganttScheduleReaderProvider`, `ganttProjectSummariesProvider`, and
  `ganttHostNavigationProvider`.
- The chart and dashboard are rendered from the existing runtime view registry
  and navigation projection. Deactivation removes contributions by plugin
  owner through the existing runtime lifecycle.

## Ownership

The example's `_ExampleScheduleReader` is deterministic sample data only.
A real product host replaces it with an adapter that derives tenant, workspace,
principal, and authorization scope from its authenticated session.

The host owns schedule persistence, authorization, idempotency, revisions,
audit/outbox, navigation, and project identity. The Gantt plugin owns neither
the project aggregate nor persistence. The plugin adapter is example
composition code; it is not a new Gantt runtime package.

The example intentionally leaves durable editing ports unconfigured. The chart
therefore remains read-only in this starter. A production host must supply the
editor, operation key source, journal, reconciler, and task ID source from its
own trusted infrastructure before enabling durable edits. Capability
visibility is never an authorization grant.

## Optional adoption

A host that does not need project scheduling does not add the `ky_gantt`
dependency, construct `GanttPlugin`, or include it in the compiled plugin
bundle. Other hosts can reuse the same Gantt package with a different adapter
and different Home/Admin/Workspace shell composition.

## Verification

The example test verifies that Gantt contributes chart/dashboard views and
navigation through the shared runtime, that owner-scoped deactivation removes
those contributions, and that the dashboard receives its host schedule and
project providers.

Run from `examples/plugin_host_starter`:

```sh
flutter pub get
flutter test
flutter analyze
flutter run
```

These commands have not been executed in the current implementation
environment. The PR must not be treated as runtime-verified until CI or a
Flutter workspace runs them successfully.
