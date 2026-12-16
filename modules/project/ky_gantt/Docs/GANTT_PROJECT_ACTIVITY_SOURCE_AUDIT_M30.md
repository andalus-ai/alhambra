# Gantt project activity source audit M30

## Status

Repository-source audit and integration decision. This milestone does not add a database adapter, event table, outbox, cursor signer, or authorization implementation.

## Executive finding

The Gantt activity reader is now injectable through the plugin-host starter (M29), but the repository still has no verified production Project schedule-activity source that can safely implement it.

The closest existing implementation is KY Scrumboard's board activity recorder and repository. Its supplied repository is explicitly in-memory, and its activity vocabulary is Scrumboard-specific. It is not a durable Project audit log and must not be adapted as if it were one.

Project Management contains project workflow, portfolio, governance and read-model services, but the audited package has no dependency on Gantt and no generic durable schedule-event reader. `ky_project_core` currently exposes project value types, not an event-store/outbox abstraction. The host composition audit also cautions against guessing persistence backends or treating general app storage as Project data.

## Source inventory

| Candidate | Observed implementation | Decision |
|---|---|---|
| `ky_gantt` host activity port | `GanttScheduleActivityReader` and optional `GanttScheduleActivityPageReader`; validated immutable pages and UI | Keep as the consumer-facing port. It must remain storage-neutral. |
| `ky_scrumboard` activity model | `ScrumActivity` with board/task event types and presentation metadata | Do not reuse as the canonical Project schedule audit schema. It is board-specific. |
| `ky_scrumboard` repository | `ScrumActivityRepository` exposes load/replace/add/clear; supplied `InMemoryScrumActivityRepository` holds a process-local list | Test/demo implementation only. It does not prove durability, tenant isolation, transactional writes or authorization. |
| `BoardActivityRecorder` | Creates process-local activity IDs from clock microseconds plus an in-process sequence and prepends to a supplied list | Useful for board presentation behavior only; not a durable, collision-safe host event identity source. |
| `ky_project_management` | Project portfolio/governance/workflow repositories and services | No verified generic durable schedule activity read port or persisted event source found in this audit. |
| `ky_project_core` | Project IDs, date range, member reference and status primitives | No event-store, audit-log or outbox contract found. |
| Plugin-host starter | Optional activity-reader injection added in M29 | Composition seam only; example fake is not a production adapter. |

## Architectural decision

Do not implement M30 as a Gantt-owned database adapter or as a wrapper around the Scrumboard in-memory repository.

The authoritative event must be written by the host in the same transaction as the corresponding schedule mutation (or through a transactional outbox whose delivery and deduplication semantics are explicitly defined). Gantt should read a bounded, authorized projection of those host-owned events.

The existing `GanttScheduleActivityReader` / `GanttScheduleActivityPageReader` ports remain the correct presentation boundary. A future host adapter may map its own event model to `GanttScheduleActivity`; it must not leak persistence entities, raw payloads, internal actor identifiers, or authorization decisions into Gantt.

## Required host source contract before adapter implementation

A production implementation must identify and document all of the following before code is written:

1. **Authoritative write path** — the exact Project schedule command handler/repository that creates, updates, deletes tasks and changes dependencies/status/progress.
2. **Atomic event capture** — audit/outbox append committed atomically with the schedule mutation, or a documented outbox relay with stable event identity, retry and deduplication behavior. No UI callback or best-effort post-save append.
3. **Trusted scope** — tenant, workspace, principal and project scope derived from the authenticated host session; route parameters and plugin view state are not trusted.
4. **Per-request authorization** — authorize every page read, including cursor continuation and after membership/role revocation. A cursor or snapshot token is never an authorization grant.
5. **Stable event identity and order** — immutable event ID and occurrence timestamp; total order `occurredAt DESC, eventId DESC`; corrections are new events rather than mutation of historical identity/time.
6. **Bounded keyset pagination** — no offset pagination; cursor binds tenant/workspace/principal/project, filters, sort and last ordering tuple. Tampering, cross-scope replay and stale cursor handling fail closed.
7. **Snapshot semantics** — explicitly choose snapshot-consistent pages with retained immutable snapshot IDs, or best-effort keyset semantics. Snapshot expiry returns the typed expiry outcome and requires refresh.
8. **Disclosure-safe projection** — host-authored localized summary and only approved task/actor labels; no raw event payload or sensitive fields.
9. **Retention and deletion** — defined retention, legal hold, privacy deletion/anonymization and cursor/snapshot lifetime behavior.
10. **Real adapter evidence** — integration tests against the actual persistence/authorization adapter for transaction rollback, lost response after commit, duplicate delivery, cross-tenant replay, cursor tampering, revocation, concurrent inserts/deletes, snapshot expiry and retention.

## Ownership and dependency direction

- Project schedule command handlers and persistence own authoritative event creation.
- A host-owned Project activity query/adapter owns authorization, scoping, cursor validation, persistence queries and safe DTO mapping.
- `ky_gantt` owns only the reader port, validation and activity presentation.
- `ky_scrumboard` may retain its own board activity model and repository; it must not become a dependency of Gantt or Project Management for schedule audit.
- `ky_project_core` should receive a shared activity contract only if multiple Project capabilities demonstrate a real shared domain need. Do not add a speculative generic event framework in this milestone.
- Plugin composition injects the host adapter into Gantt through the M29 seam. Products that do not enable Gantt must not acquire a Gantt dependency.

## Next implementation gate

M31 should trace the actual Project schedule write path and its persistence owner. If that path already emits durable audit/outbox records, implement a thin host-side query adapter and run the Gantt conformance suite against it. If it does not, first design the smallest transactional Project schedule audit/outbox extension at the actual mutation boundary.

Do not select Hive, SQLite, Sembast, or another store based on availability elsewhere in the repository. Do not add an activity table or migration until the authoritative Project schedule persistence backend, tenant key, transaction boundary, encryption requirements, backup/retention policy and deployment owner are verified.

## Validation evidence and limitations

- Inspected the repository Git tree and the Gantt host contracts.
- Inspected `ScrumActivity`, `ScrumActivityRepository`, `InMemoryScrumActivityRepository`, `BoardActivityRecorder` and `BoardActivityQuery`.
- Inspected `ky_project_management/pubspec.yaml`, `ky_scrumboard/pubspec.yaml`, Project module contributor rules and the existing Project host-composition audit.
- Confirmed the supplied Scrumboard repository is process-local and its activity API permits replacement/clearing.
- Confirmed `ky_project_core` currently contains project primitives and no event/outbox contract in its audited source tree.
- This is a repository source audit, not proof that no external consuming host has its own event store or adapter.
- No Flutter/Dart formatter, analyzer, package test, integration test or CI run was executed. No production durability or security claim is made.
