# Project schedule write-path audit M31

## Status

Source-trace and architecture decision. No production schedule repository, event table, migration or outbox is added because the audited Project schedule paths are legacy in-memory/demo implementations and no authoritative durable schedule aggregate was identified.

## Executive finding

There is no single verified production Project schedule write path in the current repository tree that can serve as the source of Gantt activity.

The code paths that look like schedule/task ownership are transitional:
- `ky_project/lib/project/task_manage.dart` defines `Task`, `TaskColumn`, Riverpod `tasksProvider` and `TasksNotifier`. Create/update/delete/dependency/progress-like operations mutate only StateNotifier in-memory lists. There is no repository, transaction, tenant scope, revision, command idempotency or durable audit/outbox.
- `construction/models/schedule.dart` and `construction/states/scheduled_provider.dart` define construction schedule values and a StateNotifier list. `AddScheduleDialog` and `ScheduleTab` call that notifier directly for create/update/delete. This is a vertical-specific, process-local schedule path; it must not be treated as a general Project/Gantt source.
- `ky_project_management` is a Project portfolio/governance capability. Its `ProjectSnapshotStore` is a generic host callback for scoped JSON snapshots; the known consumers are created portfolio records, portfolio views, delivery command views and status-update preferences. It is not a task schedule repository or append-only event log.
- `ProjectPortfolioReadPort` is explicitly read-only and returns portfolio records, not task schedules.
- `ProjectPortfolioRepository` returns demo portfolio data. The host-authorized portfolio query path is separate from task schedule persistence.
- `ky_gantt` correctly defines `GanttScheduleReader` and `GanttScheduleEditor` host ports. Those ports have no concrete production adapter in the audited Project modules.

## Traced paths

### Legacy general Project task board

1. UI in `ky_project/lib/project/task_manage.dart` reads `taskColumnsProvider` and `tasksProvider`.
2. Providers instantiate `TaskColumnsNotifier` and `TasksNotifier` without injected repositories.
3. Methods `addTask`, `updateTask`, `deleteTask`, `moveTaskToColumn`, `toggleTaskCompletion`, `changePriority`, `startTimeTracking`, `stopTimeTracking`, `addDependency`, and `removeDependency` replace the local state list.
4. No durable command boundary or audit event is emitted.

Decision: keep this code classified as legacy/demo state. Do not bridge it into Gantt host snapshots or activity feed. A future migration must first inventory imports/routes/public consumers and replace the state notifier with host-injected read/command ports behind a compatibility window.

### Construction schedule

1. `construction/models/schedule.dart` defines an Indonesian-language construction `Schedule` value with project ID, activity, date range, progress and PIC.
2. `construction/states/scheduled_provider.dart` creates an empty `StateNotifierProvider`; add/update/delete operate only on process-local list state.
3. `construction/widgets/add_scheduled_tab.dart` writes directly to the notifier for create/edit/delete.
4. `construction/widgets/scheduled_tab.dart` filters the same local list by project ID and displays it.

Decision: construction owns its domain-specific schedule semantics, but the current provider is not durable. If construction later contributes tasks to Gantt, implement an explicit construction-to-Gantt host adapter over the authoritative construction repository. Do not make Gantt depend on construction models or merge construction-specific schedule fields into a generic task model.

### Project Management portfolio storage

1. `ProjectSnapshotStore` exposes read/write of one JSON snapshot, scoped by tenant/workspace/principal through a host callback.
2. `ProjectPortfolioLegacyStorageContext` composes four known snapshot keys: created portfolio, portfolio views, delivery command views and status update preferences.
3. `projectSnapshotStorageContextProvider` fails closed when the host has not supplied this context.
4. `ProjectCreatedPortfolioRepository` serializes portfolio metadata, milestones, risks and team members to a single snapshot.
5. `ProjectPortfolioReadPort` is a separate read-only host query interface.

Decision: do not overload this snapshot abstraction for high-churn schedule commands or append-only audit history. Its current interface does not provide compare-and-set, transaction, revision, append, idempotency or query pagination semantics.

## Ownership decision

- `ky_project_core`: neutral Project IDs/references/value types only; do not add storage technology or Gantt UI contracts here.
- Project Management: owns Project lifecycle/governance and, after an explicit domain design, may own a generic Project schedule aggregate/command boundary if the product requires it.
- Construction: owns construction-specific schedule semantics and authoritative schedule persistence for construction projects.
- Gantt: owns timeline visualization and interaction intent only; host supplies schedule reader/editor and activity reader.
- Host/application integration: composes trusted tenant/workspace/principal context, authorization, durable repository adapters, transaction and plugin provider overrides.
- Audit/outbox: must be emitted at the actual successful domain mutation boundary, not from a UI widget, Riverpod state change or Gantt callback.

## Why no generic schedule command service is added here

The repository does not establish:
- a canonical task aggregate and identity domain shared by Project Management and Construction;
- a durable task repository or selected production database for the general Project task board;
- an existing transactional outbox/event log at the task mutation boundary;
- authoritative tenant/workspace ownership and authorization semantics for each schedule writer;
- an existing revision/idempotency ledger that can be reused.

Adding a new generic task store now would create a second source of truth and likely collapse construction and general project semantics. A new outbox without an identified mutation transaction would be a best-effort side channel, not reliable audit.

## M32 implementation gates

1. Decide whether Project Management needs a generic Project schedule aggregate or whether schedule ownership remains vertical-specific (e.g. Construction).
2. Name the authoritative aggregate/repository and all create/update/delete/dependency/progress mutation handlers.
3. Select and document the host persistence adapter and its actual transaction boundary. Do not assume the portfolio JSON snapshot store is appropriate.
4. Define tenant/workspace/project authorization and principal attribution from trusted host context.
5. Add optimistic revision checks and durable idempotency at the same transaction boundary as the schedule mutation.
6. Persist immutable activity/outbox records atomically with the mutation; include stable event ID, UTC occurrence time, actor reference, project/task references and versioned event type.
7. Add a host query adapter for Gantt with per-page authorization, safe summaries, stable total ordering and bounded keyset pagination.
8. Run conformance and integration tests against the real adapter, including rollback, lost response after commit, duplicate command/event delivery, cross-tenant replay, permission revocation, concurrent pagination and retention.

## Validation evidence and limitations

- Inspected repository tree and source for legacy Project task state, Project portfolio snapshot store/context/repository, portfolio read port/provider, Gantt host schedule contracts and Construction schedule model/provider/editor widgets.
- Confirmed the general Project task board and Construction schedule provider mutate in-memory StateNotifier state directly.
- Confirmed the Project snapshot store has only read/write snapshot operations and the four documented legacy keys; it is not a schedule command/event store.
- Confirmed the portfolio read port is read-only and does not expose task schedules.
- This is a source audit of the repository's current tree, not proof that an external consuming application has no schedule persistence adapter.
- No Flutter/Dart formatter, analyzer, package tests, integration tests or CI run was executed. No production durability/security claim is made.
