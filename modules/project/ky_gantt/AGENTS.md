# KY Gantt Package Instructions

These rules supplement the repository root `AGENTS.md`.

## Ownership

- Gantt owns schedule visualization and schedule interaction presentation.
- The host/project-management module owns project aggregates, task persistence,
  tenant context, authorization, and durable writes.
- Gantt MUST NOT own project portfolio repositories or duplicate project/task
  domain models.
- Keep the package optional; no dependency from Alhambra core, plugin API,
  runtime, or neutral UI foundation back into Gantt.

## Dependency boundaries

- Do not import application route configuration, application Riverpod providers,
  or product-specific widget packages from the reusable Gantt core.
- Inject schedule queries, schedule commands, project labels, navigation,
  identity display, and permission decisions through narrow host contracts.
- UI capability declarations and hidden controls are not authorization.
- Keep persistence adapters outside the presentation package.
- Avoid parallel implementations of task date validation, dependency traversal,
  schedule health, and baseline calculations. Identify one canonical owner for
  each algorithm and adapt callers rather than copying logic.

## Public API

- The public barrel must export intentional stable APIs only.
- Remove scaffold placeholders and dead compatibility exports after a migration
  path is documented.
- Use immutable DTOs and stable IDs; do not expose Riverpod providers,
  persistence entities, or app router types as public contracts.
- Document date semantics, timezone assumptions, dependency types, and edit
  conflict behavior.

## Tests

- Unit-test timeline calculations and dependency graph behavior with injected
  clocks.
- Cover invalid/missing dependencies, cycles, self-dependencies, date range
  inversion, timezone/day-boundary behavior, and progress bounds.
- Widget-test loading, empty, error, read-only, narrow-width, keyboard, and
  accessibility behavior.
- Test host adapter mapping and plugin lifecycle separately.
- Never claim durable writes or authorization from an in-memory fake.

## Validation

Run formatter, analyzer, and tests from this package in its actual workspace.
If path dependencies or missing public types prevent execution, report the exact
failure and do not mark validation as passed.
