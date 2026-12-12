# KY Gantt inspector host command integration M12

## Implemented

- Connected inspector task-kind, start/end date, milestone-date, dependency assignment, and progress callbacks to the host schedule command path.
- Inspector edits are exposed only when both a host `GanttScheduleEditor` and host `GanttScheduleOperationKeySource` are configured.
- Each edit is built from the selected task in the current host snapshot using `GanttScheduleCommandFactory.updateTask`, preserving its exact revision, ID, and project scope.
- Commands use the shared `GanttScheduleOperationSession` and dispatcher, so ambiguous retries reuse the exact operation/key and revision conflicts clear stale operations while refreshing the snapshot.
- No local optimistic mutation or `TasksNotifier` write is used.

## Deliberately not enabled

- Dependency clearing: the current immutable task `copyWith` cannot distinguish “leave unchanged” from “set nullable dependency to null”. The UI therefore does not submit a clear operation.
- Create/delete: the current inspector has no explicit create/delete interaction with suitable confirmation and error states. Factories remain available, but no UI affordance is enabled.
- Undo: requires a host-owned compensating-command contract and is not represented as local state reversal.
- Crash-safe recovery: the shared operation session remains in-memory only; durable journaling belongs to the host.

## Host responsibilities

The host must enforce tenant/workspace/principal authorization, idempotency persistence, optimistic concurrency, dependency integrity, transactional persistence, audit/outbox, and revision generation. UI capability gates are not security boundaries.

## Validation

The GitHub repository interface does not provide a Dart/Flutter runtime. Formatting, analyzer, and Flutter tests have not been executed here; CI evidence is required before merge.
