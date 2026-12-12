# Project Domain Consolidation — M2

**Status:** first canonical contract slice implemented; legacy migration intentionally deferred.

## Implemented in this slice

`ky_project_core` now exports Flutter-independent primitives:

- `ProjectId`: opaque non-empty identifier; preserves caller-supplied ID format.
- `ProjectReference`: cross-module reference with optional display label.
- `ProjectStatus`: generic project lifecycle, intentionally distinct from delivery health.
- `ProjectDateRange`: validates date ordering and supports inclusive endpoint containment.
- `ProjectMemberReference`: references a host identity principal with optional project-local role and allocation percentage.

This gives downstream Project Management, Gantt, Scrumboard, Dashboard, Proposal and Construction packages a stable vocabulary without forcing them to share persistence models.

## Ownership decisions

- Project identity primitives belong to `ky_project_core`; actual project persistence/aggregate ownership remains with the Project Management capability until adapter migration is complete.
- Identity profile data belongs to Alhambra Identity. Project Core stores only a stable principal reference.
- Workspace/tenant context and authorization remain host/backend responsibilities.
- Delivery health (on track / at risk / blocked) is not a project lifecycle status.
- Budget/accounting remains outside Project Core; project-specific budget planning can be a projection or bounded feature, while authoritative ledger operations stay in Finance.
- Task and schedule canonical ownership is not decided in this slice. Gantt and Scrumboard currently have distinct product semantics and must not be collapsed by name alone.

## Explicitly not migrated

No existing `Project`, `Task`, team, schedule, budget, portfolio or construction models were removed or rewritten. In particular, `ProjectPortfolioItem` is a UI/read-model-shaped type with portfolio metrics, risks, milestones, team display data and custom attributes; it is not safe to replace with a domain identifier or reference.

## Tests

Unit tests cover identifier validation/equality, project reference values, date-range ordering/containment, principal reference validation and allocation bounds. Run package tests in the repository's configured Flutter workspace before merge; CI evidence is required before claiming runtime validation.
