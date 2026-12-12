# Project Legacy Model Migration Audit — M2.1

**Status:** source and manifest audit completed; first safe core-value hardening included.
**Baseline:** current `main` at `d89d8e625ce817bc9f87657ca4d2b64b8da07c0a`.
**Scope:** `ky_project`, `ky_project_management`, `ky_project_core`, Gantt and Scrumboard.

## Findings

### `ky_project`

- `lib/project/project.dart` declares both `Project` and `Task`, then mixes them with Riverpod providers, generated sample records, S-curve calculation and screen widgets.
- `lib/project/team_manage.dart` independently declares `TeamMember`, `Task` and `Role`; it includes sample personal data, permission arrays, subscription-plan state, providers, dialogs and an app `main()`.
- These are not interchangeable task/member aggregates. The two `Task` types have different fields and behavior.
- The package manifest currently declares only Flutter, while inspected source imports Riverpod, fl_chart and intl. Dependency metadata must be repaired before this package can be treated as a reliably buildable downstream plugin.
- The package public entrypoint `lib/ky_project.dart` is still the generated Calculator placeholder.

### `ky_project_management`

- The package contains substantial internal project-management code (portfolio, approvals, governance, custom attributes, risks, decisions, milestone and finance-oriented workflows).
- Its public entrypoint `lib/ky_project_management.dart` is still the generated Calculator placeholder.
- Its current manifest declares only Flutter. Internal source dependency completeness and workspace resolution need a full import-to-manifest audit before package-level validation.

### Gantt

- `GanttTask` is explicitly a timeline/presentation model: it carries Flutter `Color`, progress fraction, nested visual subtasks and a single predecessor identifier.
- It should remain a Gantt adapter/view model, not become the canonical project work-item aggregate.
- The package manifest has no dependency on `ky_project_core`; integration should happen through a narrow adapter/port after schedule semantics are agreed.

### Scrumboard

- Scrumboard exposes a real public API with task, status, priority, sprint, workflow policy, repositories and controller.
- It is a board/workflow model with board-specific movement and persistence behavior, not automatically the same aggregate as the legacy Project Task or GanttTask.
- Its manifest currently has no dependency on `ky_project_core`.

### Project Core

- Project Core now provides stable project IDs/references, lifecycle status, date ranges and host-principal membership references.
- It is deliberately not a project persistence aggregate, task model, authorization system or plugin runtime.

## Migration decisions

1. Do not delete or rename either legacy `Task` type.
2. Do not merge GanttTask and ScrumTask into a single UI-heavy model.
3. Keep identity profile data and authorization outside project membership references.
4. Keep finance ledger records outside Project Core; project budget views must consume finance-owned records through an adapter.
5. Introduce explicit adapters at package boundaries, preserving legacy IDs and serialization until consumers and persisted data are inventoried.
6. Repair package manifests and public barrels before declaring these packages independently consumable plugins.

## Ordered next steps

1. Make `ky_project` a compilable package: resolve all imports in its manifest, separate app/demo entrypoints from library exports, and add package tests.
2. Replace its placeholder public barrel with deliberate exports; move the legacy Project screen behind an explicitly named compatibility library.
3. Define a canonical Project Management aggregate only after its persistence and consumers are traced.
4. Add a project read/command port for Gantt; map GanttTask as a presentation DTO.
5. Add a project read/command port for Scrumboard; map ScrumTask as a board workflow DTO.
6. Audit project member/team ownership against Alhambra Identity and Workforce before migrating TeamMember or Role.

## Implemented hardening in this slice

`ProjectMemberReference` now trims principal IDs at construction and implements value equality/hash semantics. This avoids treating whitespace variants of the same host principal as different project members. It still carries no identity profile fields or authorization grants.

## Validation

The source audit is based on repository files and manifests. Package formatter, analyzer and Flutter tests were not run in this environment; CI must execute them after the manifest and workspace issues are resolved.
