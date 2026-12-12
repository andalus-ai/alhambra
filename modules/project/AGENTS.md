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

## Consolidation safety

- Similar names are audit candidates, not proof of duplicate behavior.
- Before deleting/moving a model or service, trace serialization, persistence, call sites, tests and public exports.
- Preserve compatibility with adapters and a documented deprecation window where needed.
- Avoid splitting packages solely by screen or file count. Split only where ownership, dependency direction and release lifecycle are independently meaningful.

## Validation

For each changed package inspect `pubspec.yaml`, public barrel, README, tests and all consumers. Run formatter, analyzer and package tests in the actual workspace. Report checks that could not run; never infer test success from source inspection.
