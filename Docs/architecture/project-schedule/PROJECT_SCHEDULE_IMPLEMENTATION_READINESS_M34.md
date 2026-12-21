# Project Schedule implementation readiness audit M34

## Outcome

**Implementation is blocked pending source-tree and ownership recovery.** M34 was intended to create the pure-Dart `ky_project_schedule` domain package. The current `main` tree does not contain the Project source packages that M33 explicitly requires us to inspect and reuse. Creating a new package now would require inventing or duplicating canonical Project identifiers and contracts, so this milestone records the blocker instead of introducing an orphaned domain package.

This is a repository-state audit, not a change to the M33 domain decisions.

## Evidence checked on 2026-12-21

- M33 PR [#715](https://github.com/andalus-ai/alhambra/pull/715) is merged. Its merge commit is `4c99ed0f67c0f354ab07fbcd44a3f6cf5b3fad5c`.
- The initial audit snapshot resolved to `e7ffecbdc1f57299957f3a0462bec7c7c2587d8a`. Before PR creation, `main` advanced; the latest recursive tree was rechecked at `a7f67b2d9b187a1d0b6ee9df923d005072538bab` and the same Project source directories and M32/M33 document paths remain absent.
- The tree contains `packages/alhambra_plugin_project` and `packages/alhambra_project_test`, but does not contain `modules/project/`.
- The tree does not contain `modules/project/ky_project_core`, `modules/project/ky_project_management`, `modules/project/ky_gantt`, or any `ky_project_schedule` package.
- Direct reads of `modules/project/README.md`, `modules/project/AGENTS.md`, `modules/project/ky_project_core/pubspec.yaml` and `modules/project/ky_project_core/lib/ky_project_core.dart` return 404 on `main`.
- `modules/README.md` still describes `modules/project/` and links to files under it. This catalog entry does not match the current recursive tree.
- `Docs/capabilities/project/README.md` and `Docs/capabilities/gantt/README.md` still describe the earlier package ownership and point to Project/Gantt source paths that are absent from the current tree.
- `Docs/capabilities/project-schedule/README.md` exists, but the M32/M33 detailed documents it links to at `Docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md` and `Docs/PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md` are not present at those paths on current `main`.

The source inventory above was rechecked against the latest `main` tree SHA recorded above and direct path reads. It does not prove that the missing source was deleted from Git history or moved to another repository.

## Why package implementation is not safe yet

M33 explicitly gates implementation on confirming the existing Project ID/reference types and auditing consumers, serialized formats, and package conventions. Those gates cannot be satisfied while the canonical source packages and their local guidance are absent from the checked-out repository tree.

In particular, do not:

- Create replacement Project ID/value types in a new schedule package before locating the canonical Project Core owner.
- Add a second project aggregate or project-reference abstraction to `packages/alhambra_core` or `packages/alhambra_plugin_project`.
- Treat the portfolio plugin adapter as the Project domain owner; its manifest identifies it as a host adapter over `ky_project_management`.
- Infer that the legacy Project/Gantt source is unused or safe to delete solely because it is absent from this tree.
- Add persistence, migrations, SQLite tables, an outbox, or Gantt write adapters.

## Required recovery sequence

1. **Locate the authoritative Project source.** Check the repository history, relevant branches/tags, and any split repositories for `ky_project_core`, `ky_project_management`, `ky_gantt`, Construction schedule ownership and their package manifests.
2. **Reconcile the repository catalog.** Establish whether Project/Gantt sources were intentionally extracted, renamed, or accidentally omitted. Update `modules/README.md`, capability pages and links only after that ownership is verified.
3. **Recover the canonical contracts.** Inspect Project and Schedule IDs, references, civil-date/value types, public barrels, SDK constraints, local `AGENTS.md`, tests and all consumers/serialized fixtures.
4. **Re-run the M33 consumer inventory.** Include current Gantt host ports and operation/revision/idempotency contracts, legacy task models/providers, plugin hosts, Construction adapters and downstream consumers.
5. **Choose the correct package home.** Decide whether `ky_project_schedule` belongs in the restored `modules/project/` family or a new `packages/` capability family. Record dependency direction and optional composition before creating files.
6. **Resume implementation only after the above evidence exists.** Then implement pure-Dart values, immutable aggregate snapshots, dependency/hierarchy validation, command envelopes and read contracts with focused tests.

## M34 acceptance status

| Gate | Status |
|---|---|
| M33 design merged | Complete |
| Current repository tree inspected | Complete |
| Existing Project Core ID/reference types verified | Blocked — source absent |
| Existing Project/Gantt package conventions verified | Blocked — source absent |
| Public API and persisted consumer inventory | Blocked — canonical source unavailable |
| Correct package home selected | Blocked |
| Pure-Dart domain package implementation | Not started by design |
| Persistence, outbox, migration and Gantt write integration | Explicitly out of scope |

## Decision

Do not create `ky_project_schedule` in this M34 change. The next implementation step is a focused source-recovery/ownership milestone, not speculative domain code. Once the canonical Project sources are located and reconciled with the current tree, continue with the M33 implementation gates without changing its domain semantics unless new source evidence requires a documented ADR revision.
