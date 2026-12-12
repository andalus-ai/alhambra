# Gantt Host Command Dispatch (M6)

## Scope

M6 introduces a single host-command dispatch boundary for Gantt schedule writes:

- The dispatcher obtains the host-provided GanttScheduleEditor.
- Missing editor configuration is an explicit GanttScheduleEditorUnavailableException.
- Commands are passed unchanged, including their caller-provided idempotency key and expected revision.
- The project-scoped snapshot is invalidated after both success and failure.
- Host exceptions are rethrown; the UI must not report success or silently overwrite a conflicting revision.

## Retry and concurrency rules

The caller owns idempotency-key creation and must retain the same key for retries of one logical command. Do not create a new key when retrying an ambiguous transport failure. Update/delete commands must use the opaque revision from the latest host snapshot. A missing revision is not a valid basis for a write.

Snapshot invalidation after failure is intentional: a host may have committed before a transport error reached the client, or may have rejected a stale revision. The refreshed host snapshot is authoritative in either case.

## Remaining migration gate

The existing Gantt chart and dashboard still read TasksNotifier and several inspector/timeline callbacks still mutate that local state. This dispatcher does not yet migrate those screens, generate idempotency keys, or provide durable undo. Those paths must remain explicitly identified as legacy/local-only until the UI adapter is migrated. Do not present local edits as persisted host schedule changes.

## Validation

Tests cover successful dispatch, project-scoped invalidation, invalidation on host failure, and missing-editor rejection. Flutter format, analyze, and tests have not been executed in this environment; require CI evidence before merge.
