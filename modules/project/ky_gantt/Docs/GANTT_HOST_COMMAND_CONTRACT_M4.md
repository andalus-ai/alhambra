# Gantt M4 — Durable host schedule command contract

## Problem

The previous host editor exposed only a date-range method, while the inspector and other UI paths could mutate the local `TasksNotifier`. That interface could not represent the complete write surface and encouraged a false equivalence between local state changes and saved project changes.

## Change

The host editor now accepts a sealed command hierarchy:

- `GanttScheduleCreateTask`
- `GanttScheduleUpdateTask`
- `GanttScheduleDeleteTask`

Every command carries an idempotency key. Update and delete also require an expected host revision. The host returns a `GanttScheduleCommandResult` containing the new authoritative revision.

The editor port deliberately does not expose database, HTTP, tenant, or authorization implementation details. Those remain host responsibilities.

## Contract rules

1. Gantt must use revisions read from the host; it must never synthesize them.
2. A retry of the same logical command must reuse its idempotency key.
3. Revision conflicts must be surfaced and reconciled against a fresh host snapshot; do not silently overwrite.
4. The host must enforce tenant scope, authorization, transactional persistence, audit, and outbox policy.
5. A local state update is not evidence of persistence.

## Remaining migration

This milestone establishes the complete write envelope, but does not yet route every existing UI callback through it. The legacy `TasksNotifier` still contains local mutation methods. Until the follow-up UI adapter migration is complete, those methods must be treated as transitional presentation state only and must not be advertised as durable schedule writes.

Next work:
- add host schedule snapshot state with explicit loading/error/empty handling;
- add command dispatch for every inspector and timeline edit;
- replace local undo with a compensating host command or host-provided undo operation;
- disable unsupported editing when no host capability is installed;
- remove the legacy local mutation notifier once all consumers use the host adapter.

## Validation

Unit tests cover typed command envelopes, required revision/idempotency metadata, and authoritative result revisions. Tests were added but not executed in this GitHub editing session. Run formatter, analyzer, and full package tests in the Flutter workspace.
