# Gantt capability

**Owner:** Gantt scheduling presentation and planning interactions. The host owns authoritative project/task data, trusted scope, authorization, persistence and durable command execution.

Gantt is optional. Project Management and the reserved generic Project Schedule capability must remain usable without it, and Gantt must not become a second project/task persistence system.

## Ownership and contracts

- Gantt owns timeline visualization, viewport, filters, selection, task-bar presentation, dependency visualization and edit intent.
- The host selects the authoritative schedule domain (generic Project Schedule, Construction, or another supported vertical) and supplies project summaries, immutable schedule snapshots, a schedule editor and operation-key source.
- Revisions are opaque host metadata. Gantt preserves revisions and never manufactures them.
- Commands carry the expected revision and stable idempotency key. The host persists idempotency outcomes, authorizes every command and returns the authoritative revision.
- Capability availability and UI visibility are not authorization.

## Implementation history

- [M0 plugin boundary and ownership audit](../../GANTT_PLUGIN_BOUNDARY_M0.md)
- [M1 public API recovery](../../GANTT_PUBLIC_API_M1.md)
- [M2 removal of legacy app mechanisms](../../GANTT_HOST_DECOUPLING_M2.md)
- [M5 host snapshot lifecycle](../../GANTT_HOST_SNAPSHOT_LIFECYCLE_M5.md)
- [M6 host command dispatch](../../GANTT_HOST_COMMAND_DISPATCH_M6.md)
- [M7 dashboard host snapshot migration](../../GANTT_DASHBOARD_HOST_SNAPSHOT_M7.md)
- [M8 full chart host snapshot migration](../../GANTT_CHART_HOST_SNAPSHOT_M8.md)
- [M9 durable date-range command operations](../../GANTT_DURABLE_COMMAND_OPERATIONS_M9.md)

## Current interaction limits

The chart's date-range drag/resize path dispatches host commands only when the host editor and operation-key source are configured. Ambiguous retries reuse the same operation key; a definitive revision conflict requires reviewing a refreshed snapshot. Inspector field edits, create/delete, local undo and durable recent-edit history remain unavailable until their command and lifecycle semantics are implemented.

The legacy `TasksNotifier` remains for migration compatibility, but is not the chart/dashboard source of truth. Do not describe its local mutations as persisted schedule changes.

## Host integration checklist

1. Provide a tenant/principal-scoped `GanttScheduleReader`.
2. Provide a `GanttScheduleEditor` that validates authorization, expected revision and idempotency.
3. Provide a collision-resistant `GanttScheduleOperationKeySource`.
4. Bound portfolio reads and preserve immutable snapshots/revisions.
5. Test success, duplicate command, ambiguous transport failure, stale revision, missing ports and scope changes.
6. Run Flutter formatting, analysis, package tests and host integration tests in the actual workspace.

See the [Project capability](../project/README.md), [Gantt package README](../../../modules/project/ky_gantt/README.md) and [documentation structure](../../DOCUMENTATION_STRUCTURE.md).

## Activity feed integration

Gantt defines optional host-owned activity reader ports. The host starter can inject a single-page or paginated reader into each contributed view, but the repository currently has no production activity storage/query adapter. Do not mistake the example schedule snapshot reader or the test-only activity fake for an activity/audit implementation.

Production hosts must authorize every request and page using trusted tenant/workspace/principal context, bind opaque cursors to that context and the project/query/sort version, use the M28 total ordering, and test cursor replay/tampering, concurrent writes, revocation and snapshot retention against their real adapter.

See [M29 host activity-reader audit](../../GANTT_HOST_ACTIVITY_READER_INTEGRATION_M29.md) for the repository inventory, integration gap and acceptance criteria.


## Schedule domain ownership M32

The generic executable Project Schedule domain is reserved for a distinct optional `ky_project_schedule` capability (not yet implemented). Construction retains construction-specific schedule semantics. Gantt consumes either source through host-injected ports and must not depend directly on Project Management, Construction or a storage engine. See [M32 ownership decision](../../PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md).
