# KY Gantt

KY Gantt provides schedule visualization and task-timeline interactions for Alhambra hosts.

## Public API

Import `package:ky_gantt/ky_gantt.dart` for schedule models and host contracts. Import `package:ky_gantt/ky_gantt_ui.dart` for `GanttChartScreen` and `GanttDashboardScreen`.

The contract barrel exports:

- `GanttTask`, `GanttTaskKind`, and `KyGanttTaskDateRangeValidation` — presentation/schedule snapshot contracts.
- `GanttProjectSummary` — minimal project labels; not a project aggregate.
- `GanttScheduleReader` and `GanttScheduleEditor` — host-owned schedule ports.
- `GanttScheduleCommand` and typed create/update/delete commands — durable host write envelopes with idempotency and revision metadata.
- `GanttScheduleCommandFactory` and `GanttScheduleCommandOperation` — validated create/update/delete and date-range operations that retain the exact command/key for retries.
- `GanttScheduleOperationKeySource` — host-supplied unique operation key source; no timestamp/counter fallback is generated.
- `ganttHostScheduleSnapshotProvider` — asynchronous, project-scoped immutable host snapshots; missing host readers are explicit errors.
- `ganttScheduleCommandDispatcherProvider` — executes host-owned schedule commands and invalidates the affected snapshot after success or failure.
- `GanttScheduleOperationSession` — shared single-flight, retry-preserving operation lifecycle for chart and inspector command surfaces.
- `GanttHostNavigation` and its provider — route-independent host callbacks.

## Ownership

- Gantt owns timeline visualization, viewport, filters, selection, task-bar presentation, dependency visualization, and edit intent.
- The host owns project/task aggregates, tenant scope, authorization, persistence, durable mutations, project labels, and navigation.
- Gantt UI visibility and capability declarations are not authorization.
- `GanttTask.revision` is opaque host metadata and must be preserved; Gantt never creates revisions.

## M2 legacy-mechanism removal

- Removed seeded demo tasks from the default timeline state. The default schedule is empty; hosts must supply real schedule data.
- Replaced direct project portfolio provider access with the host-owned `ganttProjectSummariesProvider`.
- Replaced direct `go_router` navigation with `GanttHostNavigation` callbacks.
- Replaced the dashboard's product-specific `kaysir` widgets with Flutter Material UI.
- Removed the hard-coded `kaysir` local database adapter and encryption password. Preference persistence is now a host-overridable store; the default is in-memory.

## Host-backed screen behavior

Both the portfolio dashboard and full chart route read immutable host snapshots. The chart renders explicit loading and unavailable/error states and scopes its read by the selected project. Timeline filters preserve opaque host revisions.

M9 wires chart date-range drag/resize to the host command dispatcher when both a host editor and operation-key source are configured. The operation captures the exact host revision, normalized date range, project scope, and idempotency key. A failed/ambiguous attempt retains the same operation in `GanttScheduleOperationSession` and offers retry with the same key. M11 centralizes single-flight, retry, success, and revision-conflict outcomes for schedule command surfaces. M12 routes supported inspector field edits through that same lifecycle. The session is in-memory only; it is not a crash-safe journal. A typed revision conflict clears the stale pending operation and requires the user to review the refreshed snapshot before making a new edit.

M10 adds validated inspector update, create, and delete command factories with revision, identity, progress, date, and dependency checks. M12 connects supported inspector update fields (kind, dates, milestone date, dependency assignment, and progress) to the validated host command factory and shared operation session. Create/delete UI and undo remain disabled pending dedicated UX/contract work. Dependency clearing is supported through an explicit `clearDependency` task-copy intent and revision-checked host update. Local undo and recent-edit history remain unavailable. The legacy `TasksNotifier` implementation remains for migration compatibility, but it is not the chart/dashboard schedule source of truth.

A host must provide a tenant- and principal-scoped `GanttScheduleReader`, a `GanttScheduleEditor`, and a collision-resistant `GanttScheduleOperationKeySource` before enabling chart date-range edits. The host remains responsible for authorization, idempotency persistence, revision checks, and query bounds.

The package still requires full Flutter CI execution and a broader dependency/import audit before it can be called independently buildable or plugin-ready.

See [M0 boundary](../../../Docs/GANTT_PLUGIN_BOUNDARY_M0.md), [M1 public API](../../../Docs/GANTT_PUBLIC_API_M1.md), [M2 legacy mechanism removal](../../../Docs/GANTT_HOST_DECOUPLING_M2.md), [M5 host snapshot lifecycle](../../../Docs/GANTT_HOST_SNAPSHOT_LIFECYCLE_M5.md), [M6 command dispatch](../../../Docs/GANTT_HOST_COMMAND_DISPATCH_M6.md), and [M7 dashboard migration](../../../Docs/GANTT_DASHBOARD_HOST_SNAPSHOT_M7.md), and [M9 durable command operations](../../../Docs/GANTT_DURABLE_COMMAND_OPERATIONS_M9.md).

## Crash-safe schedule operation recovery

Production schedule editing is enabled only when the host supplies a durable operation journal and an authoritative idempotency reconciler, as well as the editor and key source. Gantt writes the exact operation to the journal before dispatch, reconciles it on startup, and blocks new edits while an outcome is unknown or still processing. The host must implement durable, tenant/workspace/principal-scoped storage and query the same idempotency ledger used for command execution. See [M15 recovery](../../../Docs/GANTT_OPERATION_JOURNAL_RECOVERY_M15.md).

## Host-backed task lifecycle

Task creation requires host-provided task-ID and idempotency-key sources in addition to the schedule editor. Deletion requires explicit confirmation and the exact task revision from the current host snapshot. Both commands use the shared retry/conflict lifecycle; the host remains authoritative for authorization, tenant/workspace scope, transactional persistence, dependency integrity, and idempotency. See [M14 task create/delete](../../../Docs/GANTT_TASK_CREATE_DELETE_M14.md).

## Development

Run `dart format`, `flutter analyze`, and `flutter test` from the package in its resolved workspace. Do not report checks as passing unless they have actually run.

## Alhambra plugin-host composition

KY Gantt is an optional compiled feature plugin, not a second application
runtime. The repository's
[`plugin_host_starter`](../../../examples/plugin_host_starter/README.md)
shows a host constructing `GanttPlugin`, registering its chart/dashboard views
and navigation contributions through the existing Alhambra plugin lifecycle,
and supplying schedule/project providers at the contributed-view boundary.

The example adapter is host-owned. Applications that do not need Gantt should
not depend on `ky_gantt` or register the plugin. See
[`GANTT_PLUGIN_HOST_INTEGRATION_M17.md`](../../../Docs/GANTT_PLUGIN_HOST_INTEGRATION_M17.md)
for the ownership and verification contract.

## Public UI boundary M18

Product hosts must import Gantt presentation entry points from
`package:ky_gantt/ky_gantt_ui.dart`, and schedule contracts from
`package:ky_gantt/ky_gantt.dart`. Host code must not import
`gantt/screens/`, `src/`, or other package implementation paths. The
package's internal implementation may reorganize without forcing application
hosts to change imports. See
[`GANTT_PUBLIC_UI_HOST_BOUNDARY_M18.md`](../../../Docs/GANTT_PUBLIC_UI_HOST_BOUNDARY_M18.md).

## Workspace state isolation M19

Timeline viewport, search, selection, zoom, and display-scale providers now live
in `gantt/states/gantt_workspace_state.dart`. The chart and dashboard import
this presentation-only state directly; they no longer import the old
`gantt_dashboard.dart` compatibility barrel that also exposes the local
`TasksNotifier` store.

The former local task-derived operational providers are isolated in
`gantt_legacy_task_state_adapter.dart`. The old `gantt_dashboard.dart`
barrel continues exporting both new workspace state and the legacy adapter
for compatibility during migration. New screens must not depend on the
legacy adapter or use its local task store as schedule data.

This milestone isolates dependencies; it does not delete the legacy task
store or claim every in-package consumer has been migrated. See
[`GANTT_WORKSPACE_STATE_ISOLATION_M19.md`](../../../Docs/GANTT_WORKSPACE_STATE_ISOLATION_M19.md).

## Legacy schedule-state retirement M20

Active Gantt screens are guarded against imports and references to the legacy
local task store and its derived providers. The compatibility libraries remain
available temporarily; this is deliberate until package, example, and
application consumers are fully inventoried. The guard does not claim a
repository-wide migration. See
[`GANTT_LEGACY_STATE_RETIREMENT_M20.md`](../../../Docs/GANTT_LEGACY_STATE_RETIREMENT_M20.md).

## Package consumer audit M21

The package-wide source audit confines the old local task store and its derived
providers to the explicit compatibility libraries. New code must use the
stable contract/UI barrels and host schedule snapshots. The compatibility
chain remains available while downstream consumers and the breaking-change
window are reviewed; this package-level guard does not prove external
applications have migrated. See
[`GANTT_PACKAGE_CONSUMER_AUDIT_M21.md`](../../../Docs/GANTT_PACKAGE_CONSUMER_AUDIT_M21.md).


## Legacy schedule-state compatibility

The former timeline-state implementation has been isolated in
`lib/gantt/states/gantt_legacy_task_store.dart`. It is an in-memory compatibility
store only; its local mutations, undo snapshot, and recent-edit list are not
host-backed or durable. The old `gantt_timeline_state.dart` path remains as a
forwarding facade for compatibility. New screens must use host schedule
snapshots and host command contracts instead.


## Host-owned schedule activity

M23 introduces an optional read-only `GanttScheduleActivityReader` and immutable
`GanttScheduleActivity` projection. The host supplies authorized, bounded,
newest-first activity; missing configuration is explicit. The existing local
`GanttTaskEditActivity` remains compatibility-only and must not be presented
as host audit history. No storage adapter or audit-retention policy is included.


## Host-owned schedule activity UI M24

The public `GanttScheduleActivityPanel` consumes the project-scoped host activity provider. It has distinct loading, missing-reader, error/retry, and valid-empty states; uses host event IDs for stable row identity; and exposes task selection only when the host disclosed a task ID and the host screen supplies a callback. It never falls back to local recent edits. See [M24 activity UI migration](../../../Docs/GANTT_ACTIVITY_UI_MIGRATION_M24.md).


## Host activity contract validation M25

The host activity provider now rejects over-limit responses, blank or duplicate event IDs, blank summaries, and events that are not newest-first. It preserves equal-timestamp host order and returns an immutable snapshot. Invalid data raises `GanttScheduleActivityContractException`; Gantt does not silently repair audit ordering or identity. Authorization remains the host reader's responsibility. See [M25 activity contract validation](../../../Docs/GANTT_ACTIVITY_CONTRACT_VALIDATION_M25.md).


### Host-owned activity pagination

The project activity panel supports optional cursor pagination through `GanttScheduleActivityPageReader`. Hosts that only implement the original `GanttScheduleActivityReader` remain compatible as single-page feeds. Cursors are opaque, project-scoped host tokens; the host re-authorizes every page. Gantt validates each page and the cross-page ordering/identity boundary, preserves loaded events on retryable failures, and refreshes from the first page.


### Activity pagination consistency and host conformance

Paginated activity readers declare either snapshot-consistent or best-effort behavior. Snapshot-consistent pages carry the same opaque snapshot ID; best-effort pages use a deterministic keyset order and explicitly make no immutable-snapshot promise. Hosts re-authorize every page and use typed cursor-expired/access-denied exceptions. The test-only `expectGanttScheduleActivityReaderConformance` fixture checks the visible two-page contract; each host must still test authorization, concurrent writes, cursor tampering/expiry, and retention against its own adapter.


### Activity-feed concurrency and deterministic ordering M28

Paginated host activity now has a precise total order: `occurredAt DESC`, then immutable `eventId DESC` using stable ordinal/bytewise comparison. The reusable conformance fixture checks ties within and across pages. Best-effort readers use keyset cursors over the complete ordering tuple; snapshot-consistent readers keep pages on one immutable snapshot until expiry. Hosts must test concurrent inserts/deletes, snapshot retention, cursor replay/tampering, and authorization revocation against their real adapters. See [M28 activity-feed concurrency](Docs/GANTT_ACTIVITY_FEED_CONCURRENCY_M28.md).

### Host activity-reader integration M29

The plugin-host starter accepts an optional host-owned `GanttScheduleActivityReader` and scopes it into contributed views. Implementing `GanttScheduleActivityPageReader` additionally enables cursor pagination. The starter's example reader is a test fake; the repository currently has no production activity storage/query adapter. Production hosts must enforce trusted tenant/workspace/principal authorization on every request and page, cursor scope binding, M28 ordering and concurrency/snapshot semantics. See [M29 host activity-reader audit](../../../Docs/GANTT_HOST_ACTIVITY_READER_INTEGRATION_M29.md).


## Project activity source boundary

Gantt activity is a host-owned audit projection, not local edit history. M29 added the plugin-host injection seam; M30 audited the repository and found no verified production Project schedule activity store/query adapter in-tree. The existing Scrumboard activity repository is process-local and board-specific, so it is not a production source for Gantt. Keep persistence and authorization in the host and implement a thin adapter only after the authoritative schedule mutation/event source is verified. See [M30 source audit](Docs/GANTT_PROJECT_ACTIVITY_SOURCE_AUDIT_M30.md).
