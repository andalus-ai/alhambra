# Project Plugin Contracts (M1)

**Status:** contract baseline and migration rules. This document does not yet convert legacy screens or domain services into plugins.
**Baseline:** Alhambra `main` at `be818e35c6cab35734003361a18270dfb28eb57a`.

## Existing Alhambra contracts to reuse

The current public plugin API already provides the required composition primitives:

- `AlhambraPlugin`: `metadata`, `activate(PluginContext)`, and optional `deactivate(PluginContext)`.
- `PluginMetadata`: stable plugin ID, name, semantic version string, description/author and declared `CapabilityId` values.
- `PluginContext`: host-owned UI registrars, command/context registrars and a capability service.
- UI contributions: views, navigation, commands, settings, activity bar, toolbar, status bar, context menus and workspace modes.
- Declarative package metadata: `PluginPackageManifest`, `PluginDependency`, `HostApiConstraint`, `CapabilityRequest`, and optional/required capability requirements.
- Runtime composition: the existing `PluginManager` and `ExtensionRuntime`; tests should use `AlhambraPluginTestHost` or the same runtime directly.

Do not add another ProjectPlugin base class, plugin manager, registry, manifest format, navigation registry or lifecycle coordinator. Project-specific helpers may wrap existing contracts but must not replace them.

## Important contract distinction

The current API has two related but distinct capability representations:

1. `PluginMetadata.capabilities` is a list of declared `CapabilityId` values.
2. `PluginPackageManifest.capabilities` is a list of `CapabilityRequest` values and can distinguish required from optional requests.

Do not assume the runtime `PluginContext.capabilities.supports(String)` check is authorization. Capability availability is not permission to read or mutate a project. Backend services must independently authenticate the caller, resolve trusted tenant/workspace scope and authorize each command.

The current `PluginContext` intentionally does not expose a generic project-domain service locator. Inject project query/command ports through plugin constructors from the host composition root. Avoid adding project-specific services to Alhambra Core or Plugin API.

## Stable identifier scheme

Use reverse-DNS-like identifiers owned by the Andalus namespace:

| Kind | Proposed ID |
|---|---|
| Project Management plugin | `andalus.project.management` |
| Project Planning/Gantt plugin | `andalus.project.planning.gantt` |
| Project Agile Board plugin | `andalus.project.board.scrum` |
| Project Dashboard plugin | `andalus.project.dashboard` |
| Project Proposal plugin | `andalus.project.proposal` |
| Project core read contract | `andalus.project.read` |
| Project core write contract | `andalus.project.write` |
| Project portfolio read contract | `andalus.project.portfolio.read` |
| Project schedule read/write contracts | `andalus.project.schedule.read`, `andalus.project.schedule.write` |
| Project work-item read/write contracts | `andalus.project.work_item.read`, `andalus.project.work_item.write` |

These identifiers are proposed names for new project plugins/capabilities. Before code adopts them, search the repository and existing bundled manifests for collisions. Never repurpose an existing capability ID with different semantics.

## Package ownership and dependency direction

| Package | Owns | Must not own |
|---|---|---|
| `ky_project_core` (candidate) | Stable project identifiers, project value types and neutral project ports | Flutter screens, database adapters, host identity, authorization |
| `ky_project_management` | Portfolio, project lifecycle workflows, project governance and project-specific views | Alhambra lifecycle, generic workspace/identity, generic accounting ledger |
| `ky_gantt` | Schedule visualization/editing, dependency interaction, saved Gantt views | Canonical project/task records or host persistence |
| `ky_scrumboard` | Board/sprint presentation and board-specific interaction | Canonical identity, generic task execution service |
| `ky_dashboard_project` | Project read projections and visualization | Project write authority or duplicate finance truth |
| `ky_proposal` | Proposal/intake workflow | A second canonical project aggregate |
| `ky_meeting` | Meeting lifecycle and collaboration | Project task lifecycle |
| `construction` | Construction-specific BOQ, quantity and construction controls | Generic project core |

Dependency direction: host application -> optional project plugin package -> `alhambra_plugin_api` and narrowly required Alhambra packages. Project packages may depend on a lower-level project contract package only when the dependency is acyclic and the contract is genuinely shared. Alhambra foundation packages must never depend on project packages.

## Host-injected port rules

- Define read ports and command ports separately. A read-only plugin must not receive mutation capabilities.
- Pass immutable UI/read models across the plugin boundary, not persistence entities or ORM objects.
- Inject ports explicitly in constructors. Do not use global Riverpod containers, global service locators, static mutable registries or direct imports from the transitional `alhambra/` app.
- The host adapter owns tenant/workspace filtering, authentication and authorization. The plugin must not accept an arbitrary tenant ID from a widget as proof of scope.
- Commands carry stable project/resource identifiers and an idempotency key where retries could repeat effects. The owning service enforces concurrency/revision rules.
- Keep transport, persistence and domain implementations behind host adapters. Do not couple plugin APIs to a particular database or backend framework.
- Expose UI contributions only when the plugin is activated; remove owned contributions/resources during deactivation using existing runtime lifecycle behavior.

## UI contribution rules

- Use `ViewContribution` and `NavigationContribution` for optional project surfaces.
- Navigation entries point to a contributed view ID; avoid duplicating routes in both the host and plugin unless the host router contract explicitly requires it.
- Keep labels, icons, placement and ordering as presentation metadata. They are not authorization decisions.
- Use existing command/settings/dashboard contribution contracts where appropriate. Do not build a project-specific navigation framework.
- The feature package may provide widgets, but the host controls application shell, route policy, authentication and dependency injection.

## Plugin manifest guidance

For a standalone distributable plugin, declare package metadata using the existing `PluginPackageManifest` model and the existing packaging/discovery pipeline. Keep plugin ID/version, host API range, required dependencies, optional dependencies, capability requests, platform support and source metadata consistent with `PluginMetadata`.

The manifest is not a replacement for `pubspec.yaml`, and a manifest does not make Dart code dynamically executable. Flutter plugin implementations remain compiled into the application bundle. Hosts choose which compiled plugin implementations to compose.

## Testing contract

Every project plugin should have tests for:

1. Stable plugin ID, name, version and declared capabilities.
2. Activation registers only its owned contributions.
3. Deactivation removes those contributions and disposes plugin-owned resources.
4. Missing optional host port/capability degrades in a documented way; required dependencies fail activation clearly.
5. Query ports enforce bounded requests and return immutable results.
6. Duplicate/invalid IDs, stale revisions and command errors are surfaced without silently mutating state.
7. Cross-workspace/tenant isolation is tested in the host adapter, not inferred from UI filtering.
8. The package builds/tests without importing the transitional Alhambra app.

Use `AlhambraPluginTestHost` for lifecycle/contribution tests. A test fake proves plugin behavior, not the production backend's authorization or transaction guarantees; adapter integration tests must prove those separately.

## Migration gate for M2

Do not move or delete project models yet. Before M2:
- map all project/task/schedule/budget models and their serialization/persistence consumers;
- select canonical owners and write down conversion semantics;
- identify public imports and app call sites;
- design compatibility adapters and deprecation windows;
- add characterization tests around existing behavior;
- verify package dependency constraints and testability in the repository's actual Flutter workspace.

## Current implementation gaps

The M0 inventory found that most project package public entrypoints are still generated placeholder exports, and package manifests do not yet declare the Alhambra plugin API/SDK. This M1 document records the contract to target; it does not claim the project packages already satisfy it.
