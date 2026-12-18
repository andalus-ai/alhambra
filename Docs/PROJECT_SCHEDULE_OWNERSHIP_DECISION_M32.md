# Project schedule ownership decision M32

## Status

Architecture decision record based on the merged M30 and M31 source audits. This milestone establishes capability ownership and the dependency direction. It does not create a task database, event store, outbox, command handler, or production Gantt adapter.

## Context and verified constraints

M31 found no verified production Project schedule write path:

- The general Project task board in `ky_project` mutates process-local Riverpod state and has no repository, transaction, tenant scope, revision or durable idempotency boundary.
- Construction's `ScheduleNotifier` is also process-local, but its schedule vocabulary and rules belong to the Construction vertical.
- Project Management's scoped JSON snapshot store is used for portfolio/governance snapshots and lacks schedule-oriented compare-and-set, append, command idempotency and query pagination semantics.
- `ky_project_sqlite` is specifically a Project portfolio read adapter. Its existence is not evidence of a task repository or event store.
- Gantt's schedule and activity ports are valid consumer boundaries, but no concrete production schedule adapter was verified in the audited Project packages.

The current package inventory also distinguishes Project Management, Gantt, Scrumboard, Construction and Project Core as separate responsibilities. Avoid expanding an already broad package simply because it is adjacent to Project.

## Decision

### 1. Generic Project schedule is a distinct optional capability

Reserve `ky_project_schedule` as the owner of the generic Project schedule domain when implementation begins.

It should own the generic schedule aggregate and its domain rules, including task identity, task dates, status/progress, dependency integrity, revision semantics and schedule commands. It should expose storage-neutral read/command contracts and immutable domain results.

This is a capability boundary, not approval to immediately create a duplicate in-memory task store. M33 must first design its aggregate and public contract against the existing Gantt ports and legacy consumer inventory.

### 2. Project Management remains lifecycle and governance

`ky_project_management` continues to own Project portfolio, lifecycle, governance, project-level metadata and custom attributes. It may reference schedule summaries or milestones through stable identifiers/read projections, but it must not become the owner of the generic task execution aggregate.

Do not place schedule persistence in `ProjectSnapshotStore` or conflate portfolio milestones with executable tasks.

### 3. Construction retains vertical schedule semantics

Construction remains authoritative for construction-specific schedule concepts, including construction activity semantics and their relationship to BOQ, quantity, site execution and construction workflows.

When a Construction schedule is displayed in Gantt, a host-owned adapter maps its authoritative construction records into the Gantt read model and maps supported user intents back to Construction commands. Gantt must not import Construction models or write directly to Construction state.

A generic Project schedule may be linked to Construction work through explicit references; it must not absorb or reinterpret construction-specific fields.

### 4. Gantt remains a consumer/presentation capability

Gantt owns timeline visualization, viewport state, dependency visualization, filtering, selection and schedule-edit intent. It does not own canonical tasks, persistence, authorization, tenant scope, revision assignment, idempotency ledgers or audit history.

The host composition root selects the appropriate schedule source and injects its adapter into Gantt. A host may compose generic Project Schedule, Construction, or both; neither is a mandatory dependency of Gantt.

### 5. Project Core remains narrow

Do not move task aggregates, persistence contracts, Gantt UI models or event-store abstractions into `ky_project_core` merely to make them appear shared. Add a primitive there only when multiple independent Project capabilities demonstrate a stable, framework-neutral need.

## Target dependency direction

```text
Host / Product composition
  ├── optional ky_project_management
  ├── optional ky_project_schedule
  ├── optional Construction vertical
  └── optional ky_gantt
         ↑
         └── host-owned GanttScheduleReader / Editor / Activity adapters

ky_project_core
  └── narrow shared Project identifiers and references
```

The arrows are conceptual: feature packages depend only on stable public contracts; the host owns concrete adapters and composition. Gantt must not depend on Project Management, Construction, SQLite, or a particular persistence engine.

## Required design for M33

Before implementing a schedule aggregate, M33 must:

1. Inventory existing task/schedule models, serialized shapes, route/provider consumers, public exports and tests across `ky_project`, Project Management, Gantt, Scrumboard and Construction.
2. Define the generic Project Schedule aggregate boundary and explicitly exclude Scrumboard sprint/work-item semantics and Construction-specific execution/quantity semantics.
3. Define stable task and schedule identities, project linkage, status/progress, date/time semantics, dependency graph invariants and deletion behavior.
4. Define command contracts for create, update, delete, dependency changes and progress/status changes, including expected revision and idempotency behavior.
5. Define tenant/workspace/project scope as trusted host context, with authorization performed for every read and command.
6. Define read projections that can be adapted to Gantt without leaking persistence entities or requiring a Gantt runtime dependency.
7. Plan a compatibility migration from legacy `ky_project` state only after consumer and persisted-data evidence is complete. Keep old APIs as explicit compatibility facades during the migration window.
8. Define host persistence and transactional audit/outbox requirements only after a real host backend and mutation transaction are selected.

## Non-goals and prohibited shortcuts

- No generic task persistence added to Project Management snapshots.
- No reuse of Scrumboard's in-memory activity repository as audit history.
- No direct Gantt-to-Construction or Gantt-to-Project-Management dependency.
- No second plugin manager, router, service locator or storage abstraction.
- No invented SQLite table, migration, database backend or encryption policy.
- No UI/provider callback used as the authoritative audit event boundary.
- No deletion or renaming of legacy models before consumer and serialization audits.

## Acceptance criteria

- Project package inventory and contributor rules state the new ownership boundary consistently.
- Project Management, Construction and Gantt responsibilities are explicit.
- The optional composition model supports generic schedule, Construction schedule, both, or neither.
- The ADR does not claim that a production schedule store or adapter exists.
- M33 is gated on aggregate and consumer design rather than prematurely selecting persistence.

## Evidence and validation

- M30 merged source audit: `GANTT_PROJECT_ACTIVITY_SOURCE_AUDIT_M30.md`.
- M31 merged source audit: `PROJECT_SCHEDULE_WRITE_PATH_AUDIT_M31.md`.
- Inspected `ky_project_sqlite/README.md` and its portfolio adapter: it persists/query-project portfolio projections, not tasks or schedule events.
- Inspected `ky_project_core/README.md`: its intended scope is framework-neutral Project identifiers and references.
- Inspected current Project module inventory and contributor rules.
- No Dart/Flutter source changed; no formatter, analyzer or runtime tests were required or run for this documentation-only decision.
- This decision records intended ownership; it does not assert that any generic schedule implementation is already present.
