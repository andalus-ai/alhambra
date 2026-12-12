# Gantt M3 — Host-owned route context

## Change

The full-screen Gantt route previously resolved its initial project focus through the legacy `projectPortfolioProvider`. That provider belongs to the application/project-portfolio integration, not the Gantt plugin boundary.

The route now resolves available project IDs from `ganttProjectSummariesProvider`, the narrow host-owned DTO contract introduced in M2. Unknown project IDs remain ignored by the existing route-focus policy; Gantt does not create projects or infer portfolio access.

A focused service test covers:
- accepting a trimmed project ID present in host summaries;
- ignoring an unknown project ID;
- preserving task-only route focus; and
- selecting a nested task by ID.

## Scope and limitations

This is a targeted removal of one residual application-provider reference discovered during the M3 screen audit. It is not a claim that all legacy mechanisms have been removed from the 165-file package.

The task mutation path is still local/in-memory: `TasksNotifier` owns edits and undo, and the M2 reader/editor ports are not yet the authoritative source of schedule state. In particular, the date-range and inspector edit callbacks still need a command-oriented host adapter before they can represent durable project changes.

## Required next migration

1. Replace the local task state with a host-backed schedule snapshot lifecycle, including loading/error/empty states.
2. Route every task mutation (details, type, progress, dates, dependency, deletion, and undo) through explicit host commands.
3. Disable unsupported edit affordances when the host has not supplied the relevant command capability.
4. Carry host revisions and idempotency keys through every retryable command; never synthesize a revision in Gantt.
5. Audit all package imports and cross-module consumers before removing compatibility state or moving shared schedule algorithms.

## Validation

The route-focus unit tests were added but could not be executed in this GitHub-only editing session. Run `dart format`, `flutter analyze`, and `flutter test` from the repository's Flutter workspace before merge.
