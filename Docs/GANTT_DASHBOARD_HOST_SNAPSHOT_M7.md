# KY Gantt dashboard host snapshot M7

## Status

Implemented in the Gantt dashboard screen. This milestone migrates the portfolio dashboard read path only; it does not complete the full chart workspace migration.

## Changes

- The dashboard reads the host-wide schedule through `ganttHostScheduleSnapshotProvider(null)`.
- Dashboard metrics, schedule focus, baseline variance, and dependency readiness all consume the same immutable host snapshot.
- Loading is represented by an adaptive progress indicator.
- A missing reader or failed host query is shown as an explicit unavailable/error state with retry.
- The screen no longer reads `gantt.tasksProvider` or `operationalGanttTasksProvider`.
- No sample or local in-memory task fallback is presented as authoritative data.

## Host responsibilities

The embedding host must override `ganttScheduleReaderProvider` with a tenant-scoped implementation. The null project scope requests the host-wide schedule visible to the current principal; the host must enforce authorization and tenant/workspace boundaries. Project names and navigation remain host-provided through their existing contracts.

## Remaining migration gates

- The full chart screen still consumes legacy `TasksNotifier` state.
- Inspector edits, drag-to-reschedule, local undo, and recent-edit activity are not yet routed through durable host commands.
- The dashboard is read-only with respect to schedule mutation; this milestone does not introduce write affordances.
- Host-wide reader implementations must define bounded pagination/aggregation behavior for large portfolios; the current contract returns a complete list.
- Flutter format, analyzer, and widget tests must run in repository CI before merge. No local Flutter execution is claimed by this change.

## Validation checklist

- [ ] Host reader configured: dashboard renders host schedule data.
- [ ] Reader missing: dashboard displays unavailable state, not an empty success state.
- [ ] Reader throws: dashboard displays error and supports retry.
- [ ] Returned snapshot remains immutable.
- [ ] Chart screen migration is completed in a subsequent milestone.
