# KY Gantt shared schedule operation lifecycle M11

## Implemented

- Added `GanttScheduleOperationSession`, a shared state machine for schedule command execution.
- A new operation can start only while idle; concurrent or subsequent edits are rejected while an operation is in flight or awaiting confirmation.
- Ambiguous failures retain the exact `GanttScheduleCommandOperation`; retry reuses the same command payload and idempotency key.
- A definitive `GanttScheduleRevisionConflictException` clears the stale operation after the dispatcher invalidates its snapshot. A fresh user intent must be built from the refreshed snapshot.
- Migrated the chart date-range edit flow from screen-local pending-operation fields to the shared session.
- Added tests for ambiguous retry identity/key reuse, revision-conflict clearing, and single-flight rejection.

## Scope and limitations

The session is an in-memory lifecycle, not a durable journal. It does not survive route disposal, app restart, or process failure. A host requiring crash recovery must persist operation intent/status and reconcile it against the host's idempotency store. Inspector command factories are now compatible with this session, but inspector widgets remain read-only until their callbacks are wired to this shared lifecycle with widget-level retry/conflict tests.

## Host responsibilities

The host remains authoritative for authorization, tenant/workspace scope, idempotency persistence, optimistic concurrency, transactional persistence, dependency integrity, audit/outbox, and the resulting revision. Client-side single-flight is a UX guard, not a cross-device lock or consistency boundary.

## Validation status

Added unit tests for session success/retry/conflict/busy semantics. Flutter formatting, analysis, and tests have not been run in this environment; CI must provide that evidence.
