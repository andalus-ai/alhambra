# KY Gantt durable command operations M9

## Status

Implemented for chart date-range drag/resize. The inspector remains read-only for task-field edits.

## Host contracts

- `GanttScheduleOperationKeySource` is a host-supplied source of unique, collision-resistant keys.
- `GanttScheduleCommandFactory.updateTaskDateRange` requires a non-empty key and a non-empty host-observed task revision.
- The factory normalizes calendar dates, orders inverted endpoints, preserves milestone semantics, and carries the task's opaque revision unchanged.
- `GanttScheduleCommandOperation` captures the exact typed command and project scope. Reusing this operation reuses the same command instance and idempotency key.
- `GanttScheduleCommandDispatcher` remains the only UI write path and invalidates the scoped snapshot after success and failure.

## Chart integration

- Drag/resize affordances are enabled only when both the host editor and operation-key source are configured.
- A proposed date range is validated against the host snapshot and rejected when the task has no revision.
- The chart creates one operation per completed gesture and dispatches it through the shared dispatcher.
- Ambiguous failures retain the operation in screen state and offer a retry using the same key.
- A definitive `GanttScheduleRevisionConflictException` discards the stale operation. The refreshed snapshot must be reviewed before another edit.
- No optimistic local task mutation is performed.

## Remaining read-only capabilities

- Inspector task-field edits (title, kind, progress, dependency, direct dates) remain disabled.
- Create/delete and undo remain disabled because their user flows and conflict/retry semantics are not yet integrated.
- Pending operations are retained in the active screen state only. Hosts requiring retry continuity across route disposal or process restart must persist the operation envelope in a host-owned durable command journal; this package does not claim crash-safe client retry storage.

## Host responsibilities

- Enforce tenant/workspace/principal authorization.
- Persist idempotency records and return the original outcome for duplicate keys.
- Throw `GanttScheduleRevisionConflictException` for definitive stale-revision conflicts.
- Supply unique keys and implement transactional schedule updates, audit, and outbox semantics as required by the host.
- Return the authoritative resulting revision.

## Validation

- Added tests for revision-required operation creation, non-empty keys, normalized date ranges, exact revision propagation, same-key retries, and conflict invalidation.
- Flutter format, analyze, and package/widget tests have not been run in this environment. CI evidence is required before merge.
