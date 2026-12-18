# Generic Project Schedule domain design M33

## Status

Proposed domain contract for the future optional ky_project_schedule capability. This milestone is documentation/design only. It does not create a package, implementation, database schema, migration, command handler or production Gantt adapter.

M32 ownership decision: PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md.

## 1. Goals and ownership

Define a reusable, product-neutral schedule domain that can be composed by Project products and consumed by Gantt through host adapters. The domain must remain independent from UI, boards, database, transport and vertical-specific models.

Owns:
- A schedule belonging to exactly one Project.
- Stable schedule/task identities.
- Task title/description, planned date range, task/milestone kind.
- Lifecycle status, completion progress and planning priority.
- Multiple dependency edges and optional task hierarchy.
- Revision-aware command semantics and immutable read projections.
- Opaque references to externally owned assignees/resources.

Does not own:
- Project portfolio, lifecycle, governance, budget or accounting.
- Construction BOQ, quantities, site execution or construction activity codes.
- Scrumboard boards, sprints, columns, swimlanes or sprint membership.
- Identity/person/contact/resource master records or authorization policy.
- Time tracking, timesheets, payroll or billing.
- Gantt viewport, colors, selection, filters, saved views or widget state.
- Database, encryption, tenant provisioning, outbox implementation or transport.

## 2. Aggregate shape

Proposed aggregate root: ProjectSchedule, scoped to exactly one Project.

- scheduleId: stable opaque schedule identifier.
- projectId: canonical Project reference.
- name: optional display label, never identity.
- calendarId: optional reference to a host-owned working calendar.
- revision: opaque host revision token.
- tasks: task entities owned by this schedule.
- dependencies: explicit directed edges between tasks in this schedule.

A Project may eventually contain multiple named schedules (for example, alternatives/baselines), but the first implementation should expose one explicitly selected active schedule unless a real use case requires multi-schedule operations. Never silently merge alternatives.

Task identity is unique within a schedule: (scheduleId, taskId). Hosts may use globally unique IDs, but consumers must not assume that. IDs are opaque and never derived from labels, timestamps or list positions.

### Task fields

| Field | Semantics |
|---|---|
| taskId | Stable opaque identity within schedule |
| title | Required, normalized non-empty text |
| description | Optional content under host policy; no executable HTML |
| kind | task or milestone |
| plannedStart | Optional Project-calendar civil date |
| plannedFinish | Optional Project-calendar civil date |
| status | Domain lifecycle enum, independent of board column |
| progressBasisPoints | Integer 0–10,000; avoids floating-point drift |
| priority | Optional bounded planning priority |
| parentTaskId | Optional parent task in same schedule |
| assigneeRefs | Opaque references to externally owned people/resources |
| revision | Opaque task revision returned by authoritative host |

Do not embed UI color, avatar, localized status label, route, widget model or persistence row metadata in the domain entity.

## 3. Date semantics

Schedule dates are civil dates in the selected Project calendar, not instants. Use a validated date-only value (year/month/day); do not reinterpret dates using the device timezone.

- Both dates may be absent for an unscheduled task.
- If both exist, finish must not precede start.
- A milestone has one date: start and finish are equal.
- Create policy should require both dates or neither. Partial dates require an explicit use case.
- Working duration is derived only when a calendar implementation is available. Never infer it by subtracting UTC timestamps or assuming all days are working days.
- No timezone, holiday, working-hours or calendar engine is selected by this design.

## 4. Status, progress and priority

Initial domain statuses:
- notStarted
- inProgress
- blocked
- completed
- cancelled

Status is not a Scrumboard column. Hosts own transition policy and permissions. A board may map columns to statuses through an adapter; board column identity/order must not be stored as canonical schedule status.

Progress is an integer basis-point value from 0 to 10,000. Status and progress are related but distinct. Host policy may set progress to 10,000 when completing a task; blocked tasks may retain partial progress. Reject out-of-range progress.

Initial priority values: low, normal, high and critical. Priority is independent of board ordering.

## 5. Dependencies and hierarchy

### Dependencies

Dependencies are directed edges predecessorTaskId -> successorTaskId, not a single nullable field on a task.

Initial rules:
- Both endpoints must exist in the same schedule.
- Self-dependencies and duplicate edges are invalid.
- The graph must be acyclic.
- Deleting a task with dependency edges requires an explicit policy: reject, or atomically remove edges with an impact/result. Never leave dangling references.
- Dependency changes increment schedule revision and affected task revisions in one host transaction.
- Initial MVP relation is finish-to-start with zero lag. Other relation types, lead/lag units and calendar-aware calculations wait for a working-calendar contract.

Important Gantt compatibility gap: current GanttTask.dependsOn represents one predecessor. It cannot losslessly represent this domain graph. Do not flatten a multi-edge task to an arbitrary predecessor. Before production dependency editing, Gantt needs an additive multi-edge read/edit contract or an explicit read-only/unsupported state. Never write a lossy projection back as a full task replacement.

### Hierarchy

Optional parentTaskId supports WBS-style grouping. Parent and child belong to the same schedule; self-parenting and cycles are invalid. A parent is not automatically a roll-up summary task. Roll-up dates/progress and constraints are deferred until their policy is explicit.

## 6. Commands and concurrency

Initial typed command families:
- CreateTask
- UpdateTaskDetails
- RescheduleTask
- ChangeTaskStatus
- SetTaskProgress
- SetTaskPriority
- AssignTask / UnassignTask
- AddDependency / RemoveDependency
- MoveTaskInHierarchy
- DeleteTask

Each command envelope carries:
- command type and schema version;
- stable commandId/idempotency key from a trusted operation-key source;
- trusted host scope (tenant, workspace, principal, project, schedule);
- actor attribution from authenticated context, never UI payload;
- expected task revision for task-scoped updates/deletes;
- expected schedule revision for graph/hierarchy operations affecting cross-task invariants;
- validated domain payload.

Create has no expected task revision but remains idempotent and rejects a reused task ID with a different payload.

The host executes atomically: authorize, validate scope, deduplicate key, check revisions, validate invariants, persist state and append audit/outbox event in the same transaction, then return authoritative revisions. A duplicate key with the same canonical request returns the original result; the same key with a different request is rejected.

Reuse the concepts already present in Gantt's schedule command, operation session, journal and reconciliation ports. Do not make the domain package depend on Gantt or copy Gantt-specific classes. M34 must map contracts deliberately and document mismatches.

## 7. Read contracts

Storage-neutral immutable projections:
- ProjectScheduleSnapshot: schedule identity, Project reference, revision, calendar reference, tasks and dependency edges.
- ProjectScheduleTaskSummary: stable fields for lists/pickers.
- ProjectScheduleQuery: required schedule/Project identity, bounded filters and deterministic sort.
- Optional paged query only when a real use case requires it; use bounded keyset pagination and opaque host-authenticated cursors, not offset pagination by default.

Trusted scope comes from host composition, not route/form input. Every read is authorized and constrained by tenant/workspace/Project/schedule at the backend. Missing configuration and backend failures remain errors, never empty successful snapshots.

Read models must not expose persistence entities, raw event payloads, secrets or authorization decisions. A revision is a concurrency token, not proof of permission.

## 8. Gantt integration mapping

| Schedule domain | Gantt projection |
|---|---|
| taskId | GanttTask.id |
| title | GanttTask.title |
| civil planned dates | Gantt dates after explicit calendar mapping |
| progressBasisPoints | fraction only at UI adapter boundary |
| task/milestone kind | GanttTaskKind |
| opaque task revision | GanttTask.revision |
| dependency edge set | Future multi-edge Gantt contract required |
| status/priority/assignee refs | Separate inspector/read extensions; never overload color/labels |

Gantt may render a read-only projection when it cannot represent the full domain. It must not write a lossy projection back as a complete task. Use narrow patch commands or preserve all non-Gantt fields. Construction may provide a separate adapter from Construction-owned records; it does not implement or depend on the generic aggregate by default.

## 9. Legacy compatibility and migration matrix

| Existing source | Existing semantics | Target treatment |
|---|---|---|
| ky_project Task id/title/description | Local board identity/content | Map only after identity scope and persisted-data provenance are verified |
| createdAt | Creation instant | Audit metadata, not planned start |
| dueDate | Optional due date | Candidate planned finish; never invent start |
| priority (1–3) | Board priority | Explicit low/normal/high mapping; preserve unknown values for review |
| dependencyIds | Multiple task references | Candidate edges; validate endpoints and cycles |
| isCompleted | Boolean completion | Map only with explicit status/progress policy; false does not imply in-progress |
| columnId | Board workflow column | Keep in board adapter; not canonical schedule status |
| timeTrackingEntries/totalTimeSpent | Time tracking | Exclude; migrate only to separately owned capability |
| TaskColumn.taskIds | Board ordering/membership | Keep in board/workflow adapter |
| GanttTask | Presentation-oriented timeline model | Adapter projection only, never authoritative storage |
| Construction Schedule | Construction-specific schedule | Remains Construction-owned; no automatic generic migration |
| Scrumboard work items/sprints | Board/sprint workflow | Remain Scrumboard-owned; no automatic unification |

Migration must be staged and non-destructive:
1. Inventory code consumers, routes, exports, tests, serialized formats and real persisted data sources.
2. Identify whether legacy task data exists outside process memory; verify owner, tenant provenance and schema versions.
3. Define explicit import mapping; quarantine/report missing references, duplicate IDs, invalid dates and cycles.
4. Preserve source records and reconcile counts/checksums before cutover.
5. Add compatibility facade routing writes to the new owner only after host persistence is ready.
6. Keep rollback/read-only access until parity and production evidence are accepted.
7. Remove old providers only after repository-wide and downstream audits plus a deprecation window.

No migration is approved by M33.

## 10. Security and tenancy invariants

- Tenant/workspace/principal/Project/schedule scope comes from trusted host context.
- Authorize every query and command; scope values are not authorization.
- Enforce tenant/workspace/Project predicates in actual persistence operations.
- Re-check authorization for retries/reconciliation per host policy; idempotency keys are not bearer credentials.
- Bind idempotency records and operation journals to complete authenticated scope.
- Never accept actor IDs, tenant IDs or permission claims from untrusted UI payloads.
- Persist audit/outbox events atomically with authoritative mutations.
- Cross-tenant replay, revoked access, lost response, duplicate delivery and concurrent revision conflict require real host integration tests.

## 11. Package boundary and dependencies

Future illustrative package layout (do not create files in M33):
- ky_project_schedule.dart: stable public barrel.
- src/models/: pure domain values and immutable snapshots.
- src/commands/: typed command contracts and validation results.
- src/ports/: storage-neutral read/command interfaces.
- src/services/: pure domain validation and dependency-graph rules.
- src/adapters/: only portable adapters justified by actual consumers.

Keep it pure Dart unless a demonstrated need says otherwise. No Flutter, Riverpod, Gantt, Project Management, Construction, Scrumboard, SQLite or server/database dependency. Do not add a second plugin registry, router, service locator, repository framework or database abstraction.

## 12. M34 implementation gates

M34 may create the package and pure-Dart foundation only after:
1. Re-run repository-wide/public API consumer inventory, including task model/provider references and serialized fixtures.
2. Confirm ID type and Project/schedule identity relationship against ky_project_core without speculative Core expansion.
3. Implement date-only values and invariant tests before date arithmetic.
4. Implement immutable schedule/task/dependency values and graph validation: cycles, dangling refs, duplicates and hierarchy cycles.
5. Implement command envelopes and revision/idempotency contracts without a database adapter.
6. Add conformance tests for immutability, invalid transitions, revision conflicts and deterministic versioned serialization.
7. Verify package manifest, analyzer and tests in a real Dart environment.
8. Keep Gantt integration out of scope until multi-dependency projection and non-lossy patch semantics are designed.
9. Keep persistence, outbox and migration blocked until an authoritative host backend and transaction boundary are identified.

## 13. Acceptance criteria

- Generic Project Schedule has a clear aggregate and bounded responsibility.
- Board columns, Scrumboard sprints, Construction semantics and time tracking are not collapsed into schedule status.
- Multiple dependencies are represented without lossy conversion to current Gantt single-predecessor API.
- Date semantics are timezone-safe and calendar-aware by reference.
- Commands are revision-aware and idempotent by contract.
- Tenant and authorization responsibility remains with the host.
- Legacy migration is non-destructive and evidence-gated.
- No production storage, migration or adapter is claimed to exist.
