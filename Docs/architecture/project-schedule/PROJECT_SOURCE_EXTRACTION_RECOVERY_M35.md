# Project source extraction recovery audit M35

## Outcome

The M34 blocker is now explained by Git history: the Project family was removed from Alhambra in a commit titled **`detach project`**, but the destination repository `andalus-ai/alhambra-project` currently contains only a README. The destination README describes the intended package inventory but the source packages and referenced documentation were not transferred.

This is an incomplete extraction, not evidence that the Project implementation was intentionally retired. The original source remains recoverable from Alhambra's Git history.

## Verified repository evidence

### Source removal from Alhambra

- Removal commit: [`f489d89e4eef9e2074a83a73e3e888587979a6cd`](https://github.com/andalus-ai/alhambra/commit/f489d89e4eef9e2074a83a73e3e888587979a6cd)
- Commit message: `detach project`
- Commit timestamp: 2026-12-18 12:11:39 UTC.
- Parent commit: [`663fe7b9af984cab5e0e21b1a44774dba757eadc`](https://github.com/andalus-ai/alhambra/commit/663fe7b9af984cab5e0e21b1a44774dba757eadc).
- The parent tree contains **872 paths** under `modules/project/`, including `AGENTS.md`, package manifests, source, tests, and local documentation.
- The removal commit records the Project milestone documents as removed from Alhambra. The M32 and M33 documents were among those removed.

### Destination repository state

- Destination: [`andalus-ai/alhambra-project`](https://github.com/andalus-ai/alhambra-project)
- Default branch: `main`.
- The current recursive tree contains only `README.md`.
- The repository has one branch (`main`) and its visible commit history consists of two README-only commits.
- Its README lists `ky_project_core`, `ky_project_management`, `ky_project_schedule`, `ky_project_sqlite`, `ky_project`, `ky_gantt`, `ky_scrumboard`, `ky_dashboard_project`, `ky_proposal`, `ky_meeting`, and `construction` as intended packages, but none of those directories currently exist in the destination tree.
- The README links to `../docs/...` paths that are not present in the destination repository.

**Conclusion:** the source tree was removed from Alhambra, but the package transfer to the named destination repository is incomplete. Do not treat the README inventory as proof that packages have been migrated.

## Recovered canonical source facts

The parent commit provides enough source to establish important boundaries, without claiming the package is ready to build:

- `ky_project_core` owns `ProjectId`, `ProjectReference`, `ProjectStatus`, `ProjectDateRange`, and `ProjectMemberReference`.
- `ProjectId` is an opaque, non-empty, whitespace-normalized string. It does not assume UUID format or generate IDs.
- `ProjectReference` wraps the canonical `ProjectId` and an optional display name.
- `ProjectMemberReference` holds a host principal ID and optional project-local role/allocation. It does not copy identity profiles or grant authorization.
- `ProjectDateRange` compares calendar days using UTC date components, but accepts `DateTime`; it is not the strict date-only value object specified by M33.
- `ky_project_management` depends on `ky_project_core` by local path and owns portfolio/lifecycle/governance, not executable task scheduling.
- `ky_gantt` is a Flutter/Riverpod UI package. Its `GanttTask` is presentation-facing: string IDs, `DateTime` ranges, fractional progress, color, nested subtasks and a single `dependsOn` predecessor.
- Gantt host contracts already separate read ports and durable command ports. The host owns authorization, tenant scope, revision checks, idempotency, persistence and audit/outbox.
- The old `ky_project_core/pubspec.yaml` still declares a Flutter dependency despite its framework-neutral intent. This is a package-boundary cleanup candidate, not a reason to duplicate its identifiers.
- The existing Project/Gantt source has local `AGENTS.md` guidance and tests. Those must travel with the packages during extraction.

These facts are sourced from the source tree at parent commit `663fe7b9af984cab5e0e21b1a44774dba757eadc`. They describe that historical tree, not the current Alhambra `main` branch or a verified current destination package.

## Required extraction recovery

1. **Restore the complete source family to `andalus-ai/alhambra-project`.** Use the historical parent tree as the source of truth and preserve file contents, package-local `AGENTS.md`, tests, license files, and package-relative paths. Prefer a history-preserving subtree/filter-repo extraction where feasible; if importing a snapshot, record the source commit and retain provenance.
2. **Restore and reconcile documentation.** Transfer the Project capability, Gantt, M31, M32 and M33 documents into the destination repository's documentation architecture. Repair all relative links; do not leave README links pointing outside the repository.
3. **Audit the extracted tree before changing code.** Compare the restored paths against the 872-path historical inventory, verify package manifests and path dependencies, and inspect public barrels and tests.
4. **Reconcile Alhambra host integration.** Keep only Alhambra-owned host adapters and capability navigation in Alhambra. Replace local relative package paths with explicit package/workspace integration only after the destination package names and versioning strategy are established.
5. **Run package checks in the destination workspace.** Start with Project Core, then Management, Gantt, Scrumboard, SQLite and downstream Construction; include import/consumer searches and the Gantt host conformance tests. Do not report a package as extracted/buildable until CI verifies it.
6. **Resume M34 schedule implementation in the destination repository** after the canonical Project Core types, package conventions and consumer inventory are restored.

## Explicit non-actions

- Do not recreate Project packages inside Alhambra to work around the incomplete transfer.
- Do not create parallel `ProjectId`, `ProjectReference` or member-reference types.
- Do not change `ProjectDateRange` into a date-only type in place without checking serialized consumers.
- Do not map Gantt's single predecessor field to M33's multi-edge dependency graph by dropping edges.
- Do not move Construction BOQ/schedule semantics into generic Project Schedule.
- Do not add schedule persistence, SQLite schema, outbox or migration until the destination owner and transaction boundary are confirmed.

## M35 acceptance

| Gate | Status |
|---|---|
| Identify why Project source is absent from Alhambra | Complete — `detach project` commit identified |
| Recover historical source commit/tree | Complete — parent commit and 872 paths verified |
| Verify destination repository exists | Complete |
| Verify destination source transfer | Incomplete — README only |
| Restore complete Project source family | Next milestone |
| Reconcile docs and package dependencies | Blocked on source transfer |
| Implement M34 Schedule domain | Deferred until recovery is complete |

## Decision

M35 closes the uncertainty about where the Project source went. It does **not** claim the extraction is complete. The next work must perform a verified source transfer into `andalus-ai/alhambra-project`, preserving the historical package boundaries and tests, then continue the M33/M34 implementation plan there.
