# Gantt Host Snapshot Lifecycle (M5)

## Scope

M5 adds the read-side lifecycle required before the timeline can stop relying on its legacy in-memory task list:

- GanttTask.revision carries the opaque revision supplied by the host.
- copyWith preserves that revision unless a newer host snapshot explicitly supplies one.
- ganttHostScheduleSnapshotProvider reads through the host's GanttScheduleReader, scoped by optional project ID.
- Returned task collections are unmodifiable.
- An absent reader raises GanttScheduleUnavailableException; it is not represented as a successful empty schedule.

## Ownership and safety

The host remains authoritative for schedule data, revision issuance, tenant scope, authorization, and durable writes. Gantt does not manufacture revisions. A snapshot is a read model and must not be treated as a write acknowledgement.

The legacy TasksNotifier is still consumed by existing chart/dashboard screens and still performs local-only edits. This milestone does not claim those edits are durable, and does not yet replace that legacy state in the UI. The next integration milestone must migrate screen consumers to the async host snapshot, route every edit through GanttScheduleEditor.execute, and handle revision conflicts by reloading the host snapshot.

## Validation

Added tests cover revision preservation, missing-reader failure, project-scoped loading, and immutable snapshots. Existing command-contract tests remain.

Flutter formatting, analysis, and tests have not been executed in this environment; CI must provide that evidence before merge.
