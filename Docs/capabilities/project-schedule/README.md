# Project Schedule capability

## Status

Reserved optional capability; implementation is deferred until the incomplete Project source extraction is repaired in [`andalus-ai/alhambra-project`](https://github.com/andalus-ai/alhambra-project). The source was removed from Alhambra by the 2026-12-18 `detach project` commit, but the destination repository currently contains only its README, not the listed package directories.

See [M35 Project source extraction recovery audit](../../architecture/project-schedule/PROJECT_SOURCE_EXTRACTION_RECOVERY_M35.md) and [M34 implementation-readiness audit](../../architecture/project-schedule/PROJECT_SCHEDULE_IMPLEMENTATION_READINESS_M34.md).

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
- Reuse canonical Project Core identifiers and references from the recovered Project source; do not create parallel identity abstractions.
- Do not add storage, migration or a Gantt adapter before the authoritative owner and transaction boundary are verified.

## Milestones

- M32: ownership decision (see the M32/M33 source history and current repository documentation).
- M33: domain design merged in [PR #715](https://github.com/andalus-ai/alhambra/pull/715).
- M34: implementation-readiness gate; blocked by missing source package tree.
- M35: source extraction recovery audit; confirmed the destination repository is README-only.
- Next: restore the historical Project source family into `andalus-ai/alhambra-project`, validate it, then implement Schedule there.

## Readiness

Do not describe this capability as implemented, persisted or production-ready until package source, tests, host integration, authorization and transaction evidence exist.
