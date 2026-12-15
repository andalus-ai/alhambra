# Project host composition audit M2.17

## Status

Documentation-only audit against repository `main` at `6057930d8e9d6d26b891d0aa97ff5d6cb426a55b`.
No Project plugin, route, persistence adapter or migration was wired by this milestone.

## Findings

### 1. The standalone host does not currently compose Project Management

The standalone application entry point is `alhambra/lib/main.dart`. Its
bootstrap creates a `ProviderContainer` and overrides
`injectedProPluginsProvider` with `additionalPlugins`. It does not accept or
override `injectedDomainPluginPacksProvider`, and it does not construct a
`ProjectPortfolioReadContext`, `ProjectPortfolioReadHostScope` or
`ProjectPortfolioLegacyStorageContext`.

The app's `module_manager_provider.dart` does support a distinct
`injectedDomainPluginPacksProvider`, but its default is an empty list and the
standalone bootstrap does not provide a value for it. The Community plugin
bundle contains Navigation, Settings, Marketplace, Dashboard, Backend Monitor,
Log and Explorer; it contains no Project plugin. The Home screen composes the
generic `LayoutPluginHost` and does not import Project routes or Project
providers.

Therefore the mandatory `projectSnapshotStorageContextProvider` override is
not currently a startup blocker for the standalone app: the audited standalone
host does not mount the legacy Project repositories/screens. It will become a
required integration when a host actually composes those legacy consumers.

### 2. The Project package and host dependency are not connected

Project Management source is located at
`modules/project/ky_project_management`. Its manifest depends on
`ky_project_core` and Flutter/Riverpod. The standalone host manifest declares
a path dependency on `packages/alhambra_plugin_project`, but that path is not
present in the audited Git tree. The host manifest does not directly depend on
`ky_project_management`.

This is a concrete composition gap, not evidence that the Project package is
unused by every possible embedding host. The absent path must be reconciled
before treating the standalone app's Project plugin dependency as buildable.
Do not silently point it at `ky_project_management`: that package is not yet
a host-ready plugin adapter and its route file still imports legacy
application/feature dependencies.

### 3. Existing route definitions are not host registration

`ProjectManagementRoutes` defines a portfolio route, operational workspaces,
Gantt and Scrumboard routes. The existence of this route catalog does not
register it with the standalone app's Router or plugin runtime. The audited
standalone entry point and Community bundle do not import this catalog.

Do not infer that `/projects` is reachable in the standalone host, or that
the new asynchronous `ProjectPortfolioReadScreen` has replaced the legacy
portfolio screen. The read screen is a separate embeddable surface; route
migration and host authorization remain outstanding.

### 4. Storage and migration remain intentionally unconfigured

The legacy snapshot provider fails closed unless a host overrides it with one
authenticated `ProjectPortfolioLegacyStorageContext`. This is correct for
hosts that mount the legacy repositories. The standalone host currently opens
general Hive boxes for preferences, sessions and chat history; the audit found
no evidence that those boxes are the historical Project LocalDB source.

No source backend, cryptographic configuration, ownership mapping or
deployed Project storage location has been verified. M2.16's typed source
outcomes remain the required migration contract. Do not create a guessed Hive
or LocalDB adapter, run migration during startup, or treat route/query values
as trusted scope.

## Composition decisions

- Keep the existing Alhambra plugin runtime as the only plugin lifecycle.
- Keep Project Management as the capability owner; a future
  `alhambra_plugin_project` should be a thin compiled host adapter that
  composes existing Project APIs, not a second domain implementation.
- The adapter must receive authenticated read and storage contexts from the
  host composition root. It must not manufacture tenant/principal scope from
  UI state or route parameters.
- Add the Project domain pack through the existing
  `injectedDomainPluginPacksProvider` seam, not through the edition-gated Pro
  plugin list.
- Keep legacy routes and demo-backed screens unavailable in a production
  host until their dependencies, data sources, authorization and persistence
  contracts are explicitly wired.
- Do not make the standalone app depend on Project Management by default.
  Project-only and Project + Finance products must be able to opt in without
  pulling Project into unrelated profiles.

## Required next milestone

M2.18 should reconcile the missing `alhambra_plugin_project` path and define
the thin Project host adapter against the current public plugin API. Before
implementation, verify the exact plugin contribution contracts and package
dependency graph, then decide whether the adapter belongs under
`packages/` or beside the Project capability. Add a host bootstrap parameter
for optional domain packs (or an equivalent explicit composition object) and
test that:
1. a host can opt into Project without using the Pro edition path;
2. a host that omits Project has no Project package/runtime dependency;
3. activation/deactivation register and release only Project-owned
   contributions;
4. route/view resolution fails safely when Project is absent or deactivated;
5. authenticated read/storage contexts are required only when corresponding
   Project consumers are mounted.

Do not include a concrete persistence backend or legacy data migration in
M2.18 unless source provenance, ownership, cryptography, backup and target
durability have been independently verified.

## Validation evidence

- Inspected `alhambra/lib/main.dart`, `alhambra/pubspec.yaml`,
  `alhambra/lib/core/plugins/alhambra_community_plugin_bundle.dart`,
  `alhambra/lib/core/plugins/builtin_plugin_loader.dart`,
  `alhambra/lib/providers/module_manager_provider.dart` and
  `alhambra/lib/screens/main_home_screen.dart`.
- Inspected `modules/project/ky_project_management/pubspec.yaml`,
  `project_management_routes.dart`, the required snapshot provider,
  package README and the repository Git tree.
- Confirmed the standalone host opens only the general Hive boxes
  `alhambra_prefs`, `alhambra_sessions` and `alhambra_chat_history`.
- No formatter, analyzer, package tests, host build or CI run was executed:
  this milestone changes documentation only.
