# KY Gantt dependency clearing semantics M13

## Implemented

- Added an explicit `clearDependency` option to `GanttTask.copyWith`.
- Preserved the existing meaning of omitted or null `dependsOn`: leave the current dependency unchanged.
- Reject contradictory calls that supply both a non-null `dependsOn` and `clearDependency: true`.
- Connected the inspector's null dependency selection to the explicit clear intent.
- The resulting proposed task is validated by the existing command factory and sent through the same host revision, idempotency, dispatcher, and operation-session lifecycle as other inspector edits.
- Added tests for clearing while preserving identity/project/revision, contradictory arguments, and the generated host update command.

## Safety and ownership

- Clearing is an ordinary revision-checked update; Gantt does not delete or mutate local schedule state.
- The host must validate dependency graph integrity transactionally and enforce tenant/workspace/principal authorization.
- The existing model supports one predecessor per task. This milestone does not expand dependency cardinality or introduce relationship types.
- Create/delete UI and undo remain deferred. Their command factories are not a substitute for explicit user confirmation, lifecycle feedback, and host compensating-command semantics.

## Validation

Formatting, analyzer, and Flutter tests have not been run in this environment. CI must execute the package checks before merge.
