# Project package public API recovery — M2.2

## Outcome

Recovered intentional package entry points for `ky_project` and
`ky_project_management`, replacing generated Calculator placeholders without
moving or deleting legacy application code.

Both packages now depend on `ky_project_core` through a repository-local path
dependency. Both public barrels expose the canonical core value types.

`ky_project` is the feature facade and intentionally does not export the
legacy `Project` and `Task` declarations. Those declarations are mixed with
providers, sample data and widgets, and there are conflicting `Task`
definitions in the old source tree.

`ky_project_management` exports only reusable domain/policy types:
custom attributes and value parsing, domain-pack templates, project finance
planning records, form focus contract, and Project Core. UI screens, app
routes, repositories and application-specific projections remain internal
until their dependency and persistence contracts are independently verified.

## Dependency and ownership rules

- `ky_project_core` owns neutral Project identity, references, lifecycle
  status, date range and member references.
- `ky_project` is a composition-facing feature facade, not a second owner of
  Project identity or lifecycle value types.
- `ky_project_management` owns project portfolio/governance domain policies.
- Project finance models are planning/workflow records; Finance remains the
  accounting and posting system of record.
- Gantt and Scrumboard retain their schedule and board semantics.
- No global service locator, app route registry or new plugin lifecycle is
  introduced.

## Known migration blockers

The legacy `ky_project` source imports Flutter Riverpod, fl_chart, intl and
other app-level dependencies while its old manifest did not declare them.
This milestone does not pretend that every legacy screen is independently
buildable or migrate those files. A complete import-to-manifest and
provider-to-port migration remains a separate, measured step.

The Project Management source tree also contains UI, app routing and a large
service/repository graph. Its public API is deliberately limited to the
verified model/policy files above; a full package analysis is still required
before claiming all legacy implementation files are independently consumable.

## Validation

Public API tests cover core re-exports, custom attribute normalization and
parsing, project finance planning records and form focus normalization.
Run Flutter formatting, analysis and tests for each package in CI. Local
Flutter execution was not available during this change; CI results must be
reported separately.
