# KY Gantt package consumer audit M21

## Scope

M21 extends the M20 active-screen safeguard to the entire
`modules/project/ky_gantt/lib/` source tree. It makes the compatibility
boundary executable: old task-store APIs and mixed legacy barrels may only
appear in the small, explicit compatibility library set.

## Confirmed ownership and compatibility graph

The current source confirms this compatibility chain:

- `gantt_main.dart` forwards to `gantt_dashboard.dart`.
- `gantt_dashboard.dart` re-exports the old timeline state and legacy task
  adapter to preserve older import paths.
- `gantt_legacy_task_state_adapter.dart` derives local operational views from
  `tasksProvider` and the workspace/filter providers.
- `gantt_timeline_state.dart` still owns `TasksNotifier`, local task
  mutation methods, local undo state, and recent-edit activity.
- Active chart/dashboard screens use `gantt_workspace_state.dart` and
  host-backed schedule snapshots instead of the compatibility chain.
- The plugin-host starter composes the feature through `ky_gantt.dart` and
  `ky_gantt_ui.dart`, not the legacy barrels.

## M21 change

Add `gantt_package_consumer_audit_test.dart`. It scans every Dart file under
`lib/`, rejects new imports/exports of legacy barrels outside the documented
forwarding chain, and rejects references to legacy store/provider symbols
outside the compatibility libraries.

The compatibility chain remains intact. This is a package-source consumer
guard, not proof that external downstream applications or every repository
file have migrated. GitHub code search did not return indexed matches for the
legacy symbols, so downstream consumer absence cannot be inferred from that
search. The full repository tree confirms the plugin-host starter as a
separate public composition example, and it uses only the stable public
contract/UI barrels.

## Retirement decision

Do not remove `TasksNotifier`, undo, recent-edit state, or compatibility
exports in M21. They are still implemented and exposed for compatibility.
A later removal milestone requires either:
1. a verified repository-wide and downstream consumer inventory, or
2. a published deprecation/migration window with explicit breaking-change
   approval.

The canonical schedule remains the host snapshot and host command lifecycle.
Local state is not a fallback source of truth and must not be described as
durable.

## Validation

The package-wide audit test is added but has not been run in this environment.
Run `dart format`, `flutter analyze`, and `flutter test` from the resolved
package workspace. Review the test and CI output before merging.
