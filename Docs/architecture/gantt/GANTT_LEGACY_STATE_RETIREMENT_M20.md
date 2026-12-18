# KY Gantt legacy schedule-state retirement M20

## Objective

Prevent the retired local task store from re-entering active Gantt screens,
without deleting compatibility APIs before their consumers have been traced.

## Changes

- Add a source-level architecture test over every Dart file under
  `lib/gantt/screens/`.
- Reject imports of the mixed `gantt_dashboard.dart` barrel, the legacy
  `gantt_timeline_state.dart` store, and
  `gantt_legacy_task_state_adapter.dart` from active screens.
- Reject references to local schedule providers and recent-edit history from
  active screens.
- Keep the old libraries available as compatibility surfaces while downstream
  consumers are audited. This milestone does not claim that all package,
  example, or application consumers have been migrated.

## Ownership rule

Active screens must obtain schedule records only from the immutable host
snapshot provider and must route writes through the host command lifecycle.
Workspace selection, search, viewport and zoom remain ephemeral presentation
state. Local `TasksNotifier`, local undo and local recent-edit history are not
alternate schedule sources and must not be exposed as durable operations.

## Audit boundary

The guard covers the active screen source tree. It is intentionally not a
repository-wide consumer proof: imports elsewhere in the package, examples,
and downstream applications still require a complete dependency-graph audit.
Do not delete compatibility exports or providers until those consumers have
been identified and migrated or given a supported replacement.

## Validation

The architecture test is committed but has not been executed in this
environment. Run `dart format`, `flutter analyze`, and `flutter test` from
the resolved package workspace and review the GitHub Actions results before
treating the guard as verified.
