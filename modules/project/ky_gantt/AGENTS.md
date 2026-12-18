# KY Gantt Package Instructions

These rules supplement the repository root `AGENTS.md`.

## Ownership

- Gantt owns schedule visualization and interaction presentation.
- The host owns project aggregates, task persistence, tenant context, authorization, durable writes, and navigation.
- Gantt MUST NOT own project portfolio repositories or duplicate project/task domain models.
- Keep the package optional; no dependency from Alhambra core, plugin API, runtime, or neutral UI foundation back into Gantt.

## Dependency boundaries

- Do not import application route configuration, application Riverpod providers, or product-specific widget/storage packages from reusable Gantt presentation.
- Use host contracts for schedule reads, durable commands, project labels, navigation, identity display, and permission decisions.
- The host must enforce tenant scope, authorization, optimistic concurrency, and idempotency. UI controls and capability declarations are not security boundaries.
- Do not add a default production persistence adapter with embedded credentials, encryption keys, or passwords.
- A memory store is suitable only as an explicit preview/test default. Production hosts must override it with an appropriately scoped secure store.
- Remove seeded demo tasks from production state; sample data belongs in examples or fixtures.
- Keep legacy in-memory edit state clearly distinguished from durable host schedule state.
- Avoid duplicate task date validation, dependency traversal, schedule health, and baseline algorithms. Identify canonical ownership before deleting or copying algorithms.

## Public API

- Export intentional stable contracts only.
- Use immutable DTOs and stable IDs; do not expose persistence entities or router types.
- Durable edit requests must carry conflict/revision semantics and idempotency metadata where retries are possible.
- Document calendar date/time-zone semantics, dependency cardinality, and edit conflict behavior.

## Tests

- Cover empty/loading/error/read-only host states and missing host bindings.
- Unit-test timeline calculations and dependency graph behavior with injected clocks.
- Cover invalid/missing dependencies, cycles, self-dependencies, date inversion, timezone/day boundaries, and progress bounds.
- Test adapter mapping and plugin lifecycle separately.
- Never claim durable writes or authorization from an in-memory fake.

## Validation

Run formatter, analyzer, and tests in the actual Flutter workspace. If host-only dependencies or missing public types prevent execution, report the exact failure and do not mark validation as passed.

## Host-owned route context

- Initial project focus must resolve against `ganttProjectSummariesProvider`, never an application-owned portfolio provider.
- Route focus is presentation state only: an unknown project ID must not manufacture a project or widen the host query.
- When adding a host integration, search the entire package for stale application providers and router/storage imports; a targeted screen fix is not a package-wide decoupling claim.

## Durable schedule commands

- All schedule writes belong to the host through `GanttScheduleEditor.execute`.
- Use typed create/update/delete command envelopes; do not add direct persistence or local optimistic mutation as a substitute.
- Update/delete commands must carry the host-observed expected revision and a stable idempotency key.
- Treat the returned revision as authoritative. Never invent revisions or silently retry conflicts against stale task data.
- Until UI callbacks are wired to the host command port, local task edits must not be described as saved or durable.


## Host schedule snapshots

- Read schedule data through `ganttHostScheduleSnapshotProvider`; it returns an immutable snapshot scoped by the optional project ID.
- A missing `GanttScheduleReader` is an explicit unavailable error, not an empty schedule.
- Preserve each task's opaque host `revision` through every `copyWith` transformation. Never synthesize a revision.
- Treat snapshots as read models. Do not mutate the returned list or claim a command is persisted until the host editor accepts it.


## Host command dispatch

- Use `ganttScheduleCommandDispatcherProvider` for host schedule writes; do not call the host editor directly from presentation widgets.
- Every command must carry a caller-owned idempotency key that remains unchanged when retrying the same logical operation.
- Updates and deletes must use the exact opaque revision from the latest host snapshot. If no revision is present, reject the edit rather than inventing one.
- The dispatcher invalidates the scoped host snapshot after success and failure. A failure may represent a revision conflict or an ambiguous transport outcome; surface it and let the refreshed host snapshot become authoritative.
- Do not optimistically mutate `TasksNotifier` and describe that as a saved host schedule change. Legacy screen migration remains incomplete.


## Dashboard host snapshot migration

- The Gantt dashboard must read portfolio schedule data from `ganttHostScheduleSnapshotProvider(null)`, not the legacy `TasksNotifier` or seeded/local state.
- Missing or failed host reads must be visible as unavailable/error states; never silently substitute an empty or demo schedule.
- Host-wide reads are still subject to host-enforced tenant, workspace, and principal authorization. Gantt presentation is not an authorization boundary.
- Keep the dashboard read-only until durable command flows are explicitly wired; do not expose local-only edit or undo controls as persisted operations.
- The full chart workspace remains a separate migration gate until all reads and writes have been moved off `TasksNotifier`.


## Chart host snapshot migration M8

- The full chart route reads through `ganttHostScheduleSnapshotProvider(projectId)`; never source its schedule from `TasksNotifier`.
- Filtered task copies must preserve the opaque host revision and every identity/dependency field.
- Until each edit maps to a typed host command with stable idempotency and the latest observed revision, keep chart and inspector schedule mutation callbacks absent. Do not expose local undo as a saved operation.
- Loading, missing-reader, and host-error states must be explicit and retryable.
- Keep selection, filters, viewport, and navigation as presentation state; do not persist them as project schedule mutations.


## Durable chart date-range operations M9

- Enable date-range drag/resize only when both the host editor and host operation-key source are configured.
- Allocate an idempotency key once for each new gesture and retain the resulting `GanttScheduleCommandOperation` for retries. Never regenerate the key when retrying.
- Build updates only from a host snapshot task with a non-empty opaque revision. Carry that exact revision as `expectedRevision`.
- The host key source must provide unique, collision-resistant keys. Do not substitute timestamps, random values generated inside build, or process-local counters.
- A definitive `GanttScheduleRevisionConflictException` invalidates the snapshot and discards the stale pending operation; the user must review the refreshed schedule before creating a new intent.
- Ambiguous transport failures may be retried only with the exact same operation and key.
- Inspector edits, create/delete, and undo remain disabled until each has an equivalent typed host command flow.


## Inspector command factories M10

- Build inspector updates from both the exact current host snapshot task and a proposed immutable task; preserve identity, project scope, and the observed revision.
- Validate non-empty IDs/titles, finite progress in [0, 1], date order, dependency existence, self-dependency, and cycles before creating a command.
- Create operations must not invent a revision; delete/update operations require the exact non-empty snapshot revision.
- Allocate one host-supplied idempotency key per new user intent and retain the same operation envelope for retries.
- These factories do not enable inspector UI callbacks by themselves. Keep the inspector read-only until an operation lifecycle, conflict/retry feedback, and host capability gate are wired and tested.


## Shared schedule operation lifecycle M11

- All schedule command surfaces must use `GanttScheduleOperationSession` rather than implementing independent pending/retry state.
- A new intent is accepted only when the session is idle. While an operation is in flight or awaiting confirmation, reject additional edits.
- Ambiguous failures retain the exact operation object and idempotency key; retry must call `retry`, never rebuild the command.
- Definitive revision conflicts clear the stale operation after the dispatcher invalidates the snapshot; require a refreshed snapshot and a new user intent.
- The session is in-memory only. Do not describe it as crash-safe or durable across route/process loss; durable recovery belongs to a host operation journal.


## Inspector host-command integration M12

- Inspector task-kind, date, milestone-date, dependency-assignment, and progress edits must be absent unless both the host schedule editor and host idempotency-key source are configured.
- Build every inspector update from the exact selected task in the current host snapshot; use the validated command factory and its observed revision.
- Route inspector commands through the shared `GanttScheduleOperationSession` and dispatcher. Never write to legacy `TasksNotifier` or mutate a host snapshot optimistically.
- A new user intent receives one key; ambiguous retries reuse the exact operation. Revision conflicts discard the stale operation and require a refreshed snapshot.
- Dependency clearing uses `GanttTask.copyWith(clearDependency: true)`; do not overload `dependsOn: null` to mean clear because null also means unchanged.
- Task creation and confirmed deletion are enabled only through the M14 host-backed flows below. Undo remains disabled until a host compensating-command contract exists.


## Host-backed task creation and deletion M14

- Task creation is available only when the host supplies a schedule editor, operation-key source, and task-ID source. The host ID source must allocate IDs unique in the host's identity domain; never derive IDs from labels, timestamps, or process-local counters.
- Create commands carry a new task with no revision and use the host-supplied operation key. The host assigns the authoritative revision and enforces authorization, scope, dependency integrity, and idempotency transactionally.
- Task deletion requires explicit user confirmation and the exact opaque revision from the current host snapshot. Do not delete by ID alone or locally remove tasks optimistically.
- Both create and delete use the shared operation session and dispatcher. Ambiguous retries replay the exact operation; revision conflicts require a refreshed snapshot and a new user decision.
- A successful command invalidates the host snapshot. The UI must not claim the task is visible/removed until the refreshed host snapshot confirms it.


## Crash-safe schedule operation recovery M15

- Production schedule edits require both a host-owned `GanttScheduleOperationJournal` and a `GanttScheduleOperationReconciler`, in addition to the editor and key source. Do not enable edits until startup reconciliation reaches a safe terminal outcome.
- Persist the exact typed command, idempotency key, and project scope to the journal before dispatch. Journal writes must be durable and atomic; a journal-write failure means the command must not be dispatched.
- On startup, reconcile the journaled key against the same durable idempotency ledger used by the command editor. Never use an eventually-consistent schedule read as proof that a command did or did not commit.
- Replay only when the host definitively reports `notCommitted`. Reuse the exact operation and key. Clear only after definitive commit or revision conflict.
- Keep entries for `inProgress`, `unknown`, and ambiguous transport outcomes. Block new schedule edits until the host can resolve the outcome; do not generate a replacement command/key.
- Host journal storage must be partitioned by tenant, workspace, principal/session, and schedule as appropriate. Persist a versioned command representation and protect sensitive schedule data at rest. The Gantt package does not provide a production journal adapter.


## Host integration conformance M16

- Keep reference host adapters and conformance fixtures under `test/`; never export them or present in-memory behavior as production persistence.
- Verify idempotency keys are bound to the full canonical command payload; same-key/different-payload reuse must fail.
- Verify revision checks happen inside the host's mutation transaction, and tenant/workspace/principal scope is derived from trusted host context.
- Exercise the actual host journal and idempotency ledger together, including lost responses after commit and recovery from a newly constructed coordinator/session.
- Test that task mutation, idempotency result, revision assignment, and required audit/outbox records share the host transaction.
- Keep storage technology and database dependencies out of `ky_gantt`; the host implements the ports and runs equivalent conformance tests against its real adapter.
- The in-memory M16 fixture proves only test-process contract behavior. It does not prove durability, isolation, encryption, or production security.


## Plugin-host integration M17

- Compose KY Gantt through the existing `AlhambraPlugin`, `PluginContext`, `PluginManager`, and `PluginHostLifecycle` contracts. Never add a Gantt-specific plugin manager, registry, manifest, or lifecycle.
- Keep product-specific adapter code in the host/application. The host constructs the compiled plugin and injects schedule reader, project summaries, navigation callbacks, and any durable command infrastructure.
- Register Gantt chart/dashboard views and navigation under stable, namespaced owner IDs; rely on runtime owner-scoped cleanup during deactivation.
- Scope Riverpod host overrides to each contributed view. Do not install application-wide overrides or read app-global providers from the reusable Gantt package.
- The host reader must derive tenant/workspace/principal scope from authenticated host context and authorize each operation. Route values and plugin capability declarations are not trusted authorization inputs.
- Keep sample fixtures confined to examples/tests. Do not present sample schedule data or in-memory adapters as production persistence.
- Leave durable editing disabled unless the host supplies the editor, stable operation-key source, durable journal, authoritative reconciler, and task ID source required by the screen.
- Hosts that do not use Gantt must not acquire a dependency on `ky_gantt` or register the plugin.


## Workspace state isolation M19

- Put selection, search, viewport range, zoom, and timeline display scale in `gantt_workspace_state.dart`; these are presentation state, not project schedule records.
- New chart/dashboard screens must import workspace state directly and must not import the legacy `gantt_dashboard.dart` barrel.
- Keep host schedule snapshots as the only chart/dashboard schedule source. Never use `TasksNotifier`, `operationalGanttTasksProvider`, or `ganttTaskTitlesByIdProvider` as a host schedule substitute.
- Legacy task-derived providers are quarantined in `gantt_legacy_task_state_adapter.dart` and are compatibility-only. Do not add new consumers; remove them only after a repository-wide consumer audit.
- Preserve the old `gantt_dashboard.dart` barrel temporarily for compatibility, but do not expand its legacy exports.
- This extraction is not a full Riverpod 3 migration; StateProvider/StateNotifier cleanup requires a separate compatibility-reviewed milestone.

## Legacy schedule-state retirement M20

- Active screens under `lib/gantt/screens/` must read schedule records only from host snapshot contracts and must never import `gantt_dashboard.dart`, `gantt_timeline_state.dart`, or `gantt_legacy_task_state_adapter.dart`.
- Do not reference `tasksProvider`, `operationalGanttTasksProvider`, `selectedOperationalGanttTaskProvider`, `ganttTaskTitlesByIdProvider`, `ganttVisibleBranchTaskIdsProvider`, or `recentTaskEditsProvider` from active screens.
- Keep compatibility providers isolated until a complete package, example, and downstream consumer graph has been reviewed. The screen architecture test is not proof that all consumers have migrated.
- Do not delete legacy providers, barrels, or public symbols solely because active screens no longer use them. Provide a migration path and compatibility window first.
- Local undo and recent-edit history are not durable schedule operations. Any future undo feature requires a host-owned compensating command with revision, idempotency, authorization, and recovery semantics.

## Package consumer audit M21

- Keep legacy task-store symbols (`TasksNotifier`, `tasksProvider`, recent-edit and derived local task providers) confined to `gantt_timeline_state.dart` and `gantt_legacy_task_state_adapter.dart`.
- Do not import or export `gantt_main.dart`, `gantt_dashboard.dart`, `gantt_timeline_state.dart`, or `gantt_legacy_task_state_adapter.dart` from new feature code. The only allowed internal forwarding chain is `gantt_main.dart` -> `gantt_dashboard.dart`, `gantt_dashboard.dart` -> the timeline state/legacy adapter, and the legacy adapter -> timeline state.
- Use `ky_gantt.dart` for host contracts/models and `ky_gantt_ui.dart` for contributed screens. Use `gantt_workspace_state.dart` and the focused filter provider for presentation state.
- Keep compatibility exports until a repository/downstream consumer inventory and deprecation window justify removal. A package `lib/` test does not prove external applications have migrated.
- The M21 package consumer audit test must remain updated whenever a deliberate compatibility exception is introduced; exceptions require a documented owner and removal condition.


## Legacy task-store extraction M22

- Treat `gantt_legacy_task_store.dart` as quarantined compatibility code only. It contains in-memory task mutation, local undo, and local recent-edit state; it is not durable and must not back host schedule screens.
- `gantt_timeline_state.dart` is a forwarding facade only. Preserve its exports during the compatibility window, but do not add implementation or new consumers there.
- The legacy adapter imports the explicit legacy store directly. Do not route new feature code through either legacy library.
- Host schedule snapshots and typed host commands remain the only supported chart/dashboard schedule read/write path. Local undo must never be represented as undoing a committed host command.
- Keep legacy store symbols confined to the legacy store and adapter/facade allowlist enforced by the package consumer audit. Remove compatibility exports only after repository and downstream migration evidence plus an approved breaking-change window.


## Host-owned schedule activity M23

- Treat `GanttScheduleActivity` as a host-authored, read-only activity/audit projection. It is not derived from local edit callbacks and is not a command result.
- Obtain activity only through `ganttHostScheduleActivityProvider` and `GanttScheduleActivityReader`; a missing reader is an explicit unavailable state, never an empty-history fallback.
- The host enforces tenant, workspace, principal, project, and event visibility. Never infer actor identity or disclose restricted actor/task metadata in Gantt.
- Hosts return newest-first, bounded results with stable event IDs and absolute timestamps (prefer UTC). The summary is presentation-safe and host-localized.
- Do not adapt `GanttTaskEditActivity` into host activity or merge local recent edits into the host feed. Keep local activity compatibility isolated until consumers migrate.
- This contract does not implement persistence, audit retention, pagination, subscriptions, or a production reader. Those remain host responsibilities and require separate acceptance tests.


## Host activity UI M24

- Render authoritative activity only through `GanttScheduleActivityPanel` or another consumer of `ganttHostScheduleActivityProvider`; never read `recentTaskEditsProvider` for an activity/audit surface.
- Activity panels must be bound to an explicit project ID. Do not use the portfolio-wide null project scope as a shortcut for a project activity panel.
- Preserve host event IDs as stable widget keys. Task navigation/selection is available only when the host disclosed a task ID and the embedding screen supplies an explicit callback.
- Keep missing-reader, transport/error, loading, and valid-empty states distinct. A missing reader is not an empty activity feed.
- Do not infer actor identity, event meaning, or task metadata. Render only host-authored summary and disclosed fields.
- The legacy `GanttTaskActivityStrip` is compatibility-only; do not extend it or silently adapt local edit records into the host feed.


## Host activity contract validation M25

- The Gantt activity provider validates every host response before exposing it: maximum 20 events, non-blank unique event IDs, non-blank host-authored summaries, and newest-first timestamps.
- Equal timestamps retain host order. UTC timestamps are recommended but local DateTime values are not rejected solely for `isUtc == false`; DateTime comparisons represent the same absolute instant semantics.
- Invalid responses throw `GanttScheduleActivityContractException`. Never silently sort, truncate, deduplicate, or synthesize audit/activity data.
- This validation does not perform authorization. The host reader remains responsible for tenant/workspace/principal/project scope and event disclosure.


## Host activity pagination M26

- Implement `GanttScheduleActivityPageReader` only when the host supports cursor pagination; the legacy `GanttScheduleActivityReader` remains a compatible single-page reader.
- Treat activity cursors as opaque host tokens. Pass them back unchanged with the same project scope; never parse, synthesize, persist, or reuse them across a different project/query/principal.
- Re-authorize every page request in the host. A cursor is not an authorization credential and must be bound to the authenticated tenant/workspace/principal, project, filters, and stable sort definition.
- Return at most 20 events per page in deterministic newest-first order. Use a stable tie-breaker for equal timestamps, such as immutable event ID.
- Keep already rendered events visible while loading older pages. On page failure, preserve the feed and allow retry; refresh must restart from the first page.
- Reject duplicate event IDs and ordering violations across page boundaries. Never silently sort, deduplicate, truncate, or skip audit events.
- A null next cursor means the feed is complete. Legacy readers do not advertise pagination and must not receive non-null cursors.
- Document whether the host provides snapshot-consistent pagination or best-effort pagination under concurrent event insertion/deletion.


## Activity pagination consistency and conformance M27

- Every paginated feed must explicitly declare `snapshotConsistent` or `bestEffort` consistency on each page. Never switch modes within a cursor chain.
- Snapshot-consistent pages require one non-empty opaque `snapshotId`; every subsequent page must return the same ID. The host binds the cursor to that retained snapshot and enforces its retention/expiry policy.
- Best-effort pages must not advertise a snapshot ID. Hosts should use deterministic keyset pagination ordered by event time descending plus an immutable event-ID tie-breaker. Concurrent writes may cause omissions or changes; document this limitation.
- Re-authorize every page request. Throw `GanttScheduleActivityAccessDeniedException` when the current principal is no longer authorized; never rely on a previously issued cursor as permission.
- Throw `GanttScheduleActivityCursorExpiredException` when a cursor/snapshot is no longer usable. The UI must refresh from page one, not retry the expired cursor indefinitely.
- Keep the already displayed page visible after cursor expiry or authorization changes, but stop retrying the same cursor and offer an explicit feed refresh.
- Run `expectGanttScheduleActivityReaderConformance` against host test adapters. It checks page bounds, identity, ordering, cursor advancement, and snapshot consistency over two pages; it does not prove tenant isolation, authorization, retention, or transaction isolation.
- Host integration tests must additionally cover concurrent insert/delete, expired cursors, principal/role revocation, tenant/workspace switching, cursor tampering, and snapshot retention using the real host adapter.


## Activity-feed concurrency and deterministic ordering M28

- Paginated activity uses the total order `occurredAt DESC, eventId DESC`; the event ID comparison is stable ordinal/bytewise, never locale-sensitive.
- Event IDs and occurrence timestamps are immutable. Corrections are new events, not in-place reorderings.
- Encode the complete last-seen ordering tuple in best-effort keyset cursors; never use offsets for a mutable feed.
- Best-effort traversal may not include newly inserted head events until refresh; document behavior for inserts behind the cursor and deletions. Never repeat already-returned IDs.
- Snapshot-consistent pages must remain tied to the same immutable snapshot despite live inserts/deletes, until the documented expiry. Expired snapshots return the typed cursor-expired exception.
- Re-authorize every page. Cursors and snapshot IDs are not authorization credentials and must not be replayable across tenant, workspace, principal, project, filter, or sort scopes.
- Run host integration tests against the real storage/query and authorization adapters for equal-timestamp tie-breaks, concurrent insert/delete, snapshot stability/expiry, cursor tampering/replay, and authorization revocation.
- The portable conformance fixture validates total order within and across the first two pages; it cannot prove completeness, transaction isolation, cursor security, or tenant isolation.

## Host activity-reader implementation audit M29

- The package defines activity read ports; it does not ship a production storage/query adapter. Do not describe test fakes, the starter schedule reader, or the portable conformance helper as production activity infrastructure.
- Inject host activity through `ganttScheduleActivityReaderProvider`. A paginated implementation may additionally implement `GanttScheduleActivityPageReader`; legacy single-page readers remain compatible.
- The host starter accepts an optional activity reader and scopes it to contributed views. Missing activity configuration remains explicit; do not silently substitute local task edits or schedule data.
- Production readers derive tenant/workspace/principal from trusted host context, authorize every request/page, and bind opaque cursors to the complete scope/query/sort version.
- Apply M28 ordering exactly: `occurredAt DESC, eventId DESC` with stable ordinal/bytewise event-ID comparison. Use keyset pagination for mutable best-effort feeds.
- Snapshot-consistent readers must preserve one immutable snapshot until expiry. Return typed cursor-expired/access-denied outcomes; never treat cursor possession as authorization.
- Require real adapter integration evidence for concurrent insert/delete, cursor tampering/replay across all scope dimensions, authorization revocation, snapshot retention/expiry and page ordering before claiming production readiness.
- Track the current repository inventory and gap in `Docs/GANTT_HOST_ACTIVITY_READER_INTEGRATION_M29.md`; update it when a real host adapter is added.


## Project activity source boundary M30

- Treat `GanttScheduleActivityReader` and `GanttScheduleActivityPageReader` as consumer ports only. Do not add a Gantt-owned production database, audit log, event store or outbox.
- Do not adapt `ky_scrumboard`'s `InMemoryScrumActivityRepository` or `BoardActivityRecorder` as a durable Project schedule audit source. They are board-specific and process-local.
- A production activity adapter must query authoritative host-owned events written atomically with schedule mutations (or through a documented transactional outbox); never synthesize audit history from UI callbacks or current task snapshots.
- Host adapters derive tenant/workspace/principal/project scope from authenticated context and authorize every page request. Cursor/snapshot tokens are not authorization grants.
- Require stable immutable event identity and total ordering `occurredAt DESC, eventId DESC`; use bounded keyset pagination and explicitly document best-effort versus retained snapshot consistency.
- Map only disclosure-safe host-authored summaries and approved task/actor labels. Never expose persistence entities or raw event payloads.
- Do not select a storage backend or add a migration until the authoritative Project schedule persistence owner, transaction boundary, tenant model, encryption, backup and retention requirements are verified.
- The M30 source audit is not evidence that external hosts lack their own adapters. Keep production claims scoped to inspected repository source.
- See `Docs/GANTT_PROJECT_ACTIVITY_SOURCE_AUDIT_M30.md` before implementing a host adapter.


## Project schedule write-path audit M31

- No production Project schedule writer or durable schedule repository was verified in the current Project module tree.
- Never adapt `ky_project`'s in-memory `TasksNotifier` or Construction's in-memory `ScheduleNotifier` as a production Gantt reader/editor/activity source.
- Do not infer that Project Management's JSON `ProjectSnapshotStore` is a schedule database; it currently stores portfolio and preference snapshots and has no transactional command/event semantics.
- Keep Gantt host ports storage-neutral. A production adapter must be implemented by the owner of the authoritative schedule aggregate and injected by the host.
- Do not emit activity from UI callbacks or local state changes. The authoritative host mutation must persist its audit/outbox event atomically with the schedule change.
- See `../../../Docs/PROJECT_SCHEDULE_WRITE_PATH_AUDIT_M31.md` for the traced legacy paths and M32 gates.


## Generic schedule ownership M32

- Do not make Gantt the canonical task store or add direct dependencies on Project Management or Construction.
- The generic Project schedule domain is reserved for a separate optional `ky_project_schedule` capability. Gantt consumes it only through host-injected schedule ports.
- Construction remains owner of construction-specific schedule semantics; host adapters map supported records/commands without leaking Construction models into Gantt.
- Project Management remains portfolio/lifecycle/governance. Do not overload its JSON snapshot store for task commands or audit events.
- Keep `ky_project_core` limited to neutral identifiers/references; do not add speculative task or event-store abstractions there.
- See `Docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md` before changing schedule ownership or adding persistence.


## Generic Project Schedule contract M33

- The future schedule domain models multiple dependency edges, not just Gantt's current single predecessor field. Never flatten or round-trip a lossy projection.
- Civil Project-calendar dates require an explicit host calendar mapping; do not reinterpret them through device timezone conversion.
- Progress conversion from integer basis points to UI fraction belongs only in the adapter.
- Status, priority and assignee references are domain values, not UI colors or localized labels.
- Until Gantt has a multi-edge contract and non-lossy patch commands, a schedule that cannot be represented fully must be read-only/explicitly unsupported for those edits.
- See `../../../Docs/PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md` before changing the Gantt host schedule ports.
