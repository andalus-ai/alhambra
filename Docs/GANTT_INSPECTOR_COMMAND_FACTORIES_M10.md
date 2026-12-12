# KY Gantt inspector command factories M10

## Implemented

- `GanttScheduleCommandFactory.updateTask` builds a typed update from the current host snapshot and proposed task fields. Task ID, project ID, and opaque revision remain anchored to the observed task.
- Update validation rejects blank identity/title, non-finite or out-of-range progress, inverted date ranges, missing/self dependencies, and dependency cycles.
- `createTask` validates a new ID/title, duplicate IDs, progress, dates, and dependency graph. New tasks cannot supply a host revision; milestone dates are normalized to one calendar date.
- `deleteTask` requires the exact host revision and carries the task identity into a scoped operation.
- Every operation captures one idempotency key and project scope in `GanttScheduleCommandOperation`; retries must reuse that object.

## Deliberately not enabled

The inspector UI remains read-only. Factory availability is not equivalent to a safe UI lifecycle: create/update/delete need one shared pending-operation controller, retry feedback, revision-conflict refresh, capability gating, and widget coverage before callbacks are exposed. Undo/recent-edit history also remains disabled; it requires a separate compensating-command/audit contract, not local state reversal.

## Host responsibilities

The host remains authoritative for authorization, tenant/workspace scope, uniqueness under concurrency, dependency integrity at commit time, optimistic revision checks, idempotency persistence, transactional writes, audit/outbox, and the returned revision. Client validation is usability protection, not a security or consistency boundary.

## Validation status

Added unit coverage for revision preservation, invalid dependency graphs, duplicate create IDs, invalid progress, date normalization, and revision-safe deletion. Flutter formatting, analysis, and tests have not been run in this environment; CI must provide that evidence.
