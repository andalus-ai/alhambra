# Project legacy application extraction — M2.4

## Purpose

Turn the Project Management package into a genuinely reusable, host-composed feature plugin without deleting or silently changing the existing Project Management workflows. This milestone records the verified extraction boundary and the first safe migration sequence. It does not claim that the legacy application has already been extracted.

## Baseline and validation evidence

- Audited repository head: `c596a0b3cfd120512bfad15410e6f0baa2a7bc5c` (the M2.3 merge).
- The Package Architecture Guardrails run `48936982561` failed in `Validate package inventory and boundaries`.
- Its job log contains 371 Project Management diagnostics across 134 unique files under `modules/project/ky_project_management`. The same run also reports unrelated Proposal, Survey, Restaurant and Security package issues; those are not Project-owned remediation.
- The compatibility inventory job in that run passed.
- The current `main` has advanced beyond that audited commit. The architecture guard has not yet been re-run against the current head as part of this milestone; do not interpret the historical count as a current-head count.

## Verified package shape

The reusable public barrel at `lib/ky_project_management.dart` currently exports:
- canonical Project Core types;
- custom-attribute contracts and normalization;
- domain-pack and finance-ledger models;
- form-focus contracts; and
- the host-injected `ProjectSnapshotStore` port.

It deliberately does not export screens, routes, providers, demo repositories or presentation projections. This is the correct direction, but it is not yet sufficient to make the package independently consumable: implementation files under the same Dart package still contain app-specific imports and source dependencies.

## Legacy dependency clusters

The failing guard identifies these Project Management clusters:

| Cluster | Examples | Target ownership |
|---|---|---|
| App routing and screens | `project_management_routes.dart`, approvals, budget changes, command center, decisions, detail, evidence vault, finance, forms, procurement, risk/issues, table and projects screens | Host application / optional Project UI integration |
| Riverpod state | delivery command, portfolio, status update and timeline providers | Host composition or a UI integration package |
| Presentation widgets | approval, budget, decision, domain-extension, evidence, finance, form, procurement, risk, status, timeline and workflow panels | Project UI integration; keep domain policy out of widgets |
| Policy and query services | attention, portfolio, decision, readiness, risk, finance and workflow services | Audit individually; keep pure reusable policy in Project Management |
| Persistence adapters | legacy LocalDB/Kaysir-backed implementations | Host-owned adapters behind Project ports |

The guard's 134-file set is a diagnostic inventory, not a claim that every file must move. A source file may contain reusable policy, presentation mapping and host dependencies together; split by responsibility rather than by filename.

## First bounded extraction target

Use the Project portfolio read path as the first vertical slice, but do not move it blindly:

1. Keep `ProjectPortfolioQuery` and its filtering/sorting behavior in the reusable management capability only after its transitive services and model dependencies are verified to be UI-independent.
2. Separate the presentation-bearing parts of `ProjectPortfolioItem` (currently imports Flutter Material for health icon/color presentation) from the portable portfolio read model. Preserve existing field names and JSON representation.
3. Replace the hard-coded `ProjectPortfolioRepository` demo fixture as the production-facing source with a host-injected read port. Keep demo data explicitly named and limited to examples/tests.
4. Add contract tests for search, filtering, sorting, immutable results and empty/error behavior. Add host adapter tests for trusted tenant/workspace scope.
5. Only then migrate the portfolio provider/screen to the host-composed port. Keep the existing UI path working during the transition.

This is a staged target, not a claim that these steps have been implemented in M2.4.

## Extraction sequence

1. **Inventory consumers:** inspect all imports, public exports, serialization, tests and host route registrations before moving any file. Repository code search returning no results is not proof that no consumer exists.
2. **Extract domain contracts:** separate presentation types from reusable project records and introduce narrow read/command ports where a real host boundary exists.
3. **Move app composition:** migrate routes, Riverpod providers and widgets to a separately composed UI integration package or the host application. Do not create a second plugin manager or duplicate plugin lifecycle.
4. **Adapt persistence:** keep storage implementation in the host; use the scoped `ProjectSnapshotStore` contract. Scope is a partition, not an authorization grant.
5. **Compatibility:** preserve existing snapshot keys, JSON fields, enum names and route behavior. Add adapters and a deprecation window before removing any public/used legacy type.
6. **Guardrails:** add Project-specific dependency-boundary checks that distinguish approved host/UI integration sources from the reusable package. Do not suppress findings, add fake dependencies or add Kaysir as a runtime dependency merely to make the guard green.

## Explicit non-goals

- Do not merge Gantt schedule tasks, Scrumboard work items and Project portfolio records into one ambiguous `Task` type.
- Do not move construction BOQ, quantity-surveying or construction-budget semantics into generic Project Management.
- Do not make Project own Workspace, Identity, authorization, generic file storage or Finance accounting.
- Do not remove screens, providers, persisted data or demo workflows in this milestone.
- Do not claim that the entire Project package is decoupled until the package can analyze and test without the host application's private dependencies.

## Acceptance criteria for the implementation milestone

- Reusable Project Management public APIs compile without app-private dependencies.
- Host-specific routes, state and persistence are composed through explicit adapters.
- No persisted snapshot shape or existing workflow is silently changed.
- Project package analyzer/tests and dependency-boundary checks pass.
- Whole-repository guard failures outside Project are reported separately.
- The PR records the exact commands and CI run evidence; unrun checks are explicitly marked.

## Current status

M2.4 is an extraction plan and verified dependency audit. No legacy source files were moved or deleted in this milestone. The next implementation should begin with the portable portfolio read model and its host read port, then migrate its UI consumer only after compatibility tests are in place.
