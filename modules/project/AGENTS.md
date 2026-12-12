# Project Module Contributor Rules

These rules apply to `modules/project/**` and supplement the repository root `AGENTS.md`.

## Ownership

- Project modules are optional, downstream feature plugins for Alhambra. They do not define or extend Alhambra's generic plugin lifecycle.
- Reuse `AlhambraPlugin`, `PluginMetadata`, `PluginContext`, existing contribution registrars, `PluginPackageManifest` and the existing plugin runtime.
- Never add a Project-specific plugin manager, registry, manifest schema, navigation framework or lifecycle coordinator.
- Keep project business logic out of `alhambra_core`, `alhambra_ui`, `alhambra_plugin_api` and other neutral foundation packages.

## Domain boundaries

- `ky_project_core` is the candidate owner of neutral project contracts and stable project value types; confirm actual consumers before moving existing types.
- Project Management owns project lifecycle/portfolio/governance workflows.
- Gantt owns schedule visualization and planning interaction; Scrumboard owns board/sprint interaction.
- Dashboard owns projections only. Proposal and Meeting retain their own lifecycles and link to projects through stable references.
- Construction-specific BOQ, quantity and construction-budget semantics stay in the construction vertical.
- Workspace, identity, authorization, generic files, generic work management and finance/accounting are shared or external ownership boundaries, not duplicated project-owned infrastructure.

## Dependency and plugin rules

- Dependency direction is host -> optional project plugin -> Alhambra public contracts.
- Inject query/command ports through constructors. Do not import the transitional `alhambra/` app, use global service locators or depend on app-global Riverpod state.
- Keep read ports separate from command ports; pass immutable read models across plugin boundaries.
- Host adapters establish trusted principal, tenant and workspace scope. UI visibility and capability availability are not authorization.
- Use namespaced stable plugin/capability IDs. Search for collisions before introducing IDs.
- Compose only compiled plugin implementations; never imply arbitrary downloaded Dart code can execute.
- Activation owns registration; deactivation must clean up plugin-owned contributions/resources.

## Legacy application extraction

- Keep reusable Project domain contracts and policy separate from host routes, Riverpod application state, demo fixtures, widgets and concrete persistence adapters.
- A package may contain transitional legacy files, but do not expose them through the reusable public barrel or claim the package is host-independent while those files still require private app dependencies.
- Before moving a screen/provider/service, trace all repository imports, route registrations, tests, serialization and public exports. A failed code-search query is not proof that a symbol has no consumers.
- Prefer a separately composed UI integration package or host-owned UI layer for app-specific screens and state. Do not introduce a second plugin manager or runtime.
- Do not add Kaysir or another application package as a runtime dependency merely to silence the architecture guard. Put concrete adapters in the host and inject narrow ports.
- Preserve persisted keys, JSON fields, enum names and workflow behavior; use compatibility adapters and a deprecation window before removing used APIs.

## Consolidation safety

- Similar names are audit candidates, not proof of duplicate behavior.
- Before deleting/moving a model or service, trace serialization, persistence, call sites, tests and public exports.
- Preserve compatibility with adapters and a documented deprecation window where needed.
- Avoid splitting packages solely by screen or file count. Split only where ownership, dependency direction and release lifecycle are independently meaningful.

## Validation

For each changed package inspect `pubspec.yaml`, public barrel, README, tests and all consumers. Run formatter, analyzer and package tests in the actual workspace. Report checks that could not run; never infer test success from source inspection.

## Portfolio read lifecycle

- New portfolio consumers should use `ProjectPortfolioReadPort` and a host-owned `ProjectPortfolioReadSession`; do not use `demoProjectPortfolio` as a production repository.
- Construct the read port and session in the host composition root with trusted tenant/workspace/principal scope. Never derive authorization from scope or UI capability flags.
- Replace the session when its authenticated scope changes; never reuse cached portfolio records across tenant/workspace/principal boundaries.
- Migrate synchronous legacy providers and screens incrementally; do not silently replace their data source or break saved-view/persisted behavior.

## Async portfolio UI integration

- New UI consumers should use the host-injected async providers in `project/states/project_portfolio_read_providers.dart`.
- The host must override both `projectPortfolioReadPortProvider` and `projectPortfolioReadScopeProvider`; their defaults intentionally fail closed.
- Never use route/query values or editable UI state to construct trusted scope.
- Invalidate/recreate `projectPortfolioReadSessionProvider` when the authenticated tenant, workspace or principal changes, and when a fresh portfolio snapshot is required.
- Do not claim legacy synchronous screens are migrated until every consumer, loading/empty/error/retry state, saved view and create/edit workflow has been traced and tested.


## Atomic portfolio host binding

- Prefer overriding `projectPortfolioReadContextProvider` with one immutable `ProjectPortfolioReadContext` pairing the adapter and trusted scope.
- Build both values from the same authenticated host session; never derive scope from route/query/form values.
- On principal, tenant or workspace changes, replace the host ProviderScope/container or invalidate the context and all dependent portfolio providers before rendering the new context.
- The adapter must authorize each operation independently. Scope is a storage/query partition, not an authorization grant.
- Do not share provider containers or cached read sessions across authenticated contexts without full-scope cache partitioning.
- Keep the legacy granular providers only as a compatibility bridge; new host integrations should use the atomic context.
