# KY Gantt host-owned schedule activity contract M23

## Problem

The legacy `GanttTaskEditActivity` is emitted by the in-memory task store. It
cannot represent authoritative host audit history, edits from other users,
restart-safe history, or host-enforced actor visibility. It must not be treated
as the schedule's activity feed.

## Contract

- `GanttScheduleActivity` is an immutable read model with stable host event ID,
  kind, host-authored summary, absolute timestamp, optional task identity/title,
  and optional display-safe actor label.
- `GanttScheduleActivityReader` is host-implemented and accepts project/task
  scope plus a bounded limit.
- `ganttHostScheduleActivityProvider(projectId)` exposes an immutable,
  newest-first host result. A missing reader raises
  `GanttScheduleActivityUnavailableException`; it never silently returns an
  empty list.
- The host enforces tenant, workspace, principal, project and event visibility.
  Gantt does not authorize access or infer actor identity.

## Explicit non-goals

This milestone does not implement a database adapter, retention/archival,
server pagination/cursors, realtime subscriptions, local-to-host event
conversion, or a UI cutover. The existing local activity model remains
compatibility-only. Hosts must not use Gantt's local recent-edit list as an
audit trail.

## Validation

Contract tests cover missing-reader behavior, project scope, requested bound,
and immutable snapshots. Flutter formatting, analyzer and test execution must
run in the actual Flutter workspace; no runtime pass is claimed here.
