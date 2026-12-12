# Project Module Inventory and Plugin Boundary (M0)

**Status:** inventory and architecture proposal; no module has been migrated or removed.
**Baseline:** `main` at `702106b64fbcab63a06c727dd019f7faf40e8610` (2026-12-12).
**Scope:** `modules/project/**`.

## Executive findings

The repository contains eight independently named Flutter packages under `modules/project`, plus a legacy construction application directory. Their current package boundaries do not yet express a working project-plugin architecture:

- Seven inspected package entrypoints (`ky_project`, `ky_project_core`, `ky_project_management`, `ky_proposal`, `ky_gantt`, `ky_dashboard_project`, and `ky_meeting`) still expose the generated `Calculator.addOne` placeholder rather than their feature API.
- `ky_scrumboard` is the exception: its entrypoint exports a substantial board API.
- All eight inspected package manifests omit Alhambra plugin API/SDK dependencies and project-package dependencies. Runtime dependencies are Flutter only, except Riverpod in `ky_meeting`.
- `ky_project_management` is the largest inspected package (295 paths including metadata, tests and source). It already spans portfolio, delivery, budget/finance, approvals, decisions, procurement, risk/issues and custom attributes.
- `ky_gantt` has a large service/widget surface, including many narrowly named presentation and summary services. This is a consolidation candidate, not proof of behavioral duplication.
- `modules/project/construction` is app-shaped: it has its own `main()`, `MaterialApp`, Riverpod scope, project/BOQ/schedule models and screens. It is not a reusable plugin as-is.

These are structural findings from the checked-in tree and manifests. Similar names do not by themselves prove duplicate domain behavior.

## Inventory

| Package/path | Observed footprint | Current role inferred from source layout | M0 disposition |
|---|---:|---|---|
| `ky_project_core` | 11 paths | Intended shared project foundation; placeholder entrypoint and minimal source | Retain as candidate canonical domain/contracts layer; define scope first |
| `ky_project` | 35 paths | Legacy project screens, project/task/team, budget and finance-oriented UI/models | Map concepts to project-management before migration |
| `ky_project_management` | 295 paths | Broad project-management application and governance features | Candidate primary project-management feature package |
| `ky_gantt` | Large service/widget tree | Schedule visualization, task editing, dependencies, focus and saved views | Candidate standalone planning plugin; audit services/public API |
| `ky_scrumboard` | 131 paths | Board models, repositories, controller, persistence coordination, activity and screen | Candidate standalone agile-board plugin |
| `ky_dashboard_project` | 35 paths | Project analytics/dashboard presentation | Optional reporting plugin; no domain source of truth |
| `ky_proposal` | 14 paths | Proposal model/package | Candidate intake capability; clarify conversion to project |
| `ky_meeting` | 49 paths | Meeting, attendee, action-item and notes UI/models | Adjacent collaboration capability; integrate by references |
| `construction/` | App-shaped source tree | Construction project, BOQ, budget and schedule application | Keep as vertical/downstream app during migration |

Footprints count all paths under each package root, not only Dart source files.

## Ownership proposal

### Canonical project domain

Own project identity, lifecycle, classification, project-specific status, project dates, project custom attributes and project relationships. Do not own host identity, workspace membership, generic authorization, generic file storage, generic meeting lifecycle or generic work-item execution.

### Capability packages

- **Project Management:** portfolio and project-specific governance/workflows, consuming canonical project contracts.
- **Gantt / Planning:** schedule visualization and planning interactions, consuming project/task/schedule ports; no second canonical project/task aggregate.
- **Scrumboard:** agile board presentation and board-specific workflow; task/work-item persistence is injected.
- **Project Dashboard / Reporting:** projections over injected query ports, not another source of truth.
- **Proposal:** proposal/intake lifecycle with an explicit association/conversion contract to a project.
- **Meeting:** collaboration capability; project links to meetings/action items through stable references.
- **Construction:** vertical extension for BOQ, quantities and construction-specific budgets; reuse generic project concepts.

### Shared Alhambra infrastructure

Use existing Alhambra plugin lifecycle, capability negotiation, identity/authorization integration, workspace context, UI primitives and host services. Project plugins must not reimplement them. A workspace may contain many projects; workspace context is not project identity.

## Target composition

A host should compose only the compiled capabilities it needs:

```dart
final plugins = <AlhambraPlugin>[
  ProjectManagementPlugin(/* injected ports */),
  GanttPlugin(/* schedule and task ports */),
  ScrumboardPlugin(/* board and task ports */),
  ProjectDashboardPlugin(/* reporting query ports */),
];
```

Illustrative target only, not current API code. M1 must use the actual plugin base type, registration API, capability identifiers and version constraints from the current `alhambra_plugin_api` and SDK. Do not create a competing lifecycle or imply downloaded arbitrary Dart code can execute dynamically.

## Duplicate and overlap audit queue

These are candidates to investigate, not deletion instructions:

1. Project identity, status, dates and team/member representations across `ky_project`, `ky_project_management` and `construction`.
2. Task/work-item representations across project management, Gantt, Scrumboard and construction schedules.
3. Schedule/dependency representations across Gantt and construction.
4. Budget/cost representations across `ky_project`, project management and construction. Generic finance/accounting ownership stays outside project UI.
5. Dashboard metrics and project financial projections across `ky_project` and `ky_dashboard_project`.
6. Meeting action items versus project tasks: define linking/conversion semantics; do not merge blindly.
7. Proposal project summaries versus canonical project records.
8. Gantt service decomposition: group by timeline, dependency, selection/focus, saved views, edit/validation and presentation; merge only when behavior and invariants match.

For each candidate, record canonical owner, consumers, migration path, compatibility adapter, tests and removal evidence. Preserve existing public APIs through a documented deprecation window where consumers may depend on them.

## M1 plugin contract requirements

Each feature package should document stable namespaced plugin/capability IDs, required/optional capabilities, API version compatibility, injected query/command ports, optional route/navigation/command/dashboard/settings contributions, trusted host context, backend authorization, lifecycle/disposal, failure isolation, supported SDK versions and tests.

Do not make `alhambra_ui` depend on project packages. Dependency direction is host/application -> project plugin -> Alhambra public contracts, never Alhambra foundation -> project feature.

## Staged implementation

- **M0 — Inventory:** this document; identify packages, legacy app code, placeholder entrypoints and overlap candidates.
- **M1 — Contract baseline:** inspect plugin API/SDK; define capability IDs, contributions, injected ports and dependency direction. Add contract tests before moving feature trees.
- **M2 — Canonical ownership:** settle project/task/schedule/budget boundaries; add adapters and migration tests; remove only verified duplicates.
- **M3 — First vertical slice:** make Project Management independently composable in a host example, outside the transitional app.
- **M4 — Optional feature plugins:** integrate Gantt, Scrumboard, Dashboard and Proposal independently; link Meeting and Construction via explicit contracts.
- **M5 — Release readiness:** docs, examples, compatibility matrix, CI, API/deprecation policy and host integration tests.

## M0 validation limits

This is a source-tree and manifest inventory. No Dart/Flutter analyzer, package tests, host build or native integration tests were run. Placeholder entrypoints and TODO package metadata are follow-up work, not evidence of runtime behavior.
