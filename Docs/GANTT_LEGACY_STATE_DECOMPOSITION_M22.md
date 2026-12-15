# KY Gantt legacy task-store extraction M22

## Purpose

M22 separates the old local task-store implementation from the former timeline
state library without removing its public compatibility surface.

## Changes

- Moves the in-memory `TasksNotifier`, `tasksProvider`, local filtering,
  recent-edit history, and local undo implementation into
  `lib/gantt/states/gantt_legacy_task_store.dart`.
- Reduces `gantt_timeline_state.dart` to a forwarding facade that exports
  workspace presentation state and the legacy store.
- Updates the legacy derived-provider adapter to import the explicit legacy
  store rather than the forwarding facade.
- Extends the package consumer audit allowlist so legacy implementation and
  forwarding relationships remain explicit and testable.
- Updates package guidance and navigation documentation.

## Ownership and safety

This is a source-organization milestone, not a persistence migration. The
legacy store remains process-local and in-memory. Its undo snapshot and recent
activity are not authoritative host audit history and cannot reverse a
committed host command. Active chart/dashboard screens continue to use
host-backed immutable snapshots and typed host commands.

No compatibility provider or barrel is removed. Removal requires repository
and downstream consumer evidence, a published migration path, and an approved
breaking-change window.

## Validation

The package audit test is updated to enforce the new file boundary. Flutter
formatting, analyzer, and tests must run in the actual Flutter workspace; no
runtime validation is claimed by this change.
