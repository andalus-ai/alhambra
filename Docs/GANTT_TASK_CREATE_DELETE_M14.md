# KY Gantt host-backed task create/delete M14

## Implemented

- Added `GanttScheduleTaskIdSource` and a nullable host provider. The host owns task identity allocation; Gantt does not derive IDs from labels, timestamps, or local counters.
- Added a create-task affordance when the host configures the schedule editor, operation-key source, and task-ID source.
- Creation builds a revision-free task from the current project filter and visible timeline range, validates it through `GanttScheduleCommandFactory.createTask`, and submits it through the shared operation session and dispatcher.
- Added a task inspector delete action with an explicit confirmation dialog.
- Deletion builds a command from the exact selected host snapshot task and its opaque revision, then submits through the same operation lifecycle.
- Both actions are absent when the required host capabilities are not configured. The host snapshot is invalidated after command success or failure.

## Host responsibilities

The host must provide collision-resistant task IDs and idempotency keys, enforce tenant/workspace/principal authorization, validate dependencies and project scope transactionally, persist idempotency outcomes, assign the authoritative revision on create, and reject stale delete revisions. The returned command result is not itself a refreshed task snapshot; the host reader remains authoritative.

Ambiguous failures retain the exact operation and key for retry. Revision conflicts discard the stale operation and require a refreshed snapshot and a new user decision. The operation session remains in-memory only and is not crash-safe.

## Deliberate limits

- Create currently collects a title and uses the current timeline date range and project filter; richer task fields, custom dates, milestone creation, and dependency selection can be added as a separate UX increment.
- Delete confirmation does not imply cascade semantics. The host must reject or explicitly handle dependent tasks according to its domain policy.
- Gantt does not optimistically insert or remove tasks. The refreshed host snapshot determines the visible result.
- Undo remains disabled until the host exposes a compensating-command contract.

## Validation

The GitHub connector does not provide a Dart/Flutter runtime. `dart format`, `flutter analyze`, and `flutter test` have not been executed here; CI must provide the actual validation evidence.
