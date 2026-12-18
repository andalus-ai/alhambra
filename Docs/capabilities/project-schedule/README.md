# Project Schedule capability

## Status

Reserved optional capability. The package directory and implementation do not exist yet. See the [M32 ownership decision](../../PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md) and [M33 domain design](../../PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md).

## Responsibility

Own generic executable Project schedules: task identity/content, planned dates, task/milestone kind, lifecycle status, progress, priority, assignment references, dependency graph and revision-aware commands.

It does not own Project portfolio/governance, Scrumboard board/sprint semantics, Construction execution semantics, time tracking, identity records, authorization, persistence engine, or Gantt presentation.

## Composition

This capability is optional. A product may compose Project Management without Schedule, Schedule without Gantt, Schedule + Gantt, Construction + Gantt, or multiple schedule providers behind host adapters. No consumer should acquire it transitively unless it selects that capability.

The host owns trusted tenant/workspace/principal context, authorization, persistence, transaction boundary, idempotency ledger, audit/outbox and concrete adapters.

## Design constraints

- Pure Dart and storage-neutral by default.
- Project-calendar civil dates, not device-local instants.
- Progress uses integer basis points (0–10,000).
- Dependencies are multiple directed edges with cycle validation.
- Board columns and Scrumboard sprint membership remain separate.
- Legacy migration is non-destructive and evidence-gated.
- Gantt's current single-predecessor model is insufficient for lossless dependency editing.

## Milestones

- M32: [ownership decision](../../PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md).
- M33: [domain design](../../PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md).
- M34: pure-Dart value objects, invariants and command/read contracts only, after consumer inventory and package checks. No database adapter or migration.

## Readiness

Do not describe this capability as implemented, persisted or production-ready until package source, tests, host integration, authorization and transaction evidence exist.
