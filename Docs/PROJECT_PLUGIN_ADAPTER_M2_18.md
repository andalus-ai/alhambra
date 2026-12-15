# Project plugin adapter M2.18

## Outcome

Introduces the first compiled host adapter at
`packages/alhambra_plugin_project`, satisfying the path already declared by
the standalone application's package manifest. It is deliberately limited to
the asynchronous, read-only Project portfolio screen.

## Reused contracts

- `AlhambraPlugin` and `PluginMetadata` from
  `alhambra_plugin_api`.
- `PluginContext`, `ViewRegistrar`, `NavigationRegistrar`,
  `ViewContribution`, `NavigationContribution` and
  `NavigationGroup` from the same API.
- Existing `PluginManager` activation/deactivation and owner-scoped
  contribution cleanup.
- `ProjectPortfolioReadContext`, `ProjectPortfolioReadHostScope` and
  `ProjectPortfolioReadScreen` from `ky_project_management`.
- `AlhambraPluginTestHost` for real runtime lifecycle tests.

No Project-specific plugin manager, router, service locator, data adapter or
duplicate portfolio model was added.

## Adapter behavior

Plugin ID: `andalus.project.management`.

On activation, the plugin registers exactly:
- View: `andalus.project.management.portfolio`.
- Navigation group: `andalus.project.management`.
- Navigation entry: `andalus.project.management.open_portfolio`.

The view wraps the asynchronous read screen in
`ProjectPortfolioReadHostScope`, binding the port and scope atomically. The
host constructs this context from trusted authenticated state. The plugin
requires a non-empty opaque `sessionRevision`; the host must recreate the
plugin instance when principal, tenant or workspace changes.

On deactivation, the existing PluginManager removes all contributions owned
by the plugin ID. The adapter allocates no independent resources.

## Explicit non-goals

- No legacy `ProjectManagementRoutes` registration.
- No demo or synchronous legacy portfolio provider.
- No Project write, Finance, Gantt or Scrumboard surface.
- No storage provider override or snapshot migration.
- No dynamic loading of downloaded Dart code.
- No standalone Community opt-in by default.

The standalone host still chooses whether to include this compiled plugin by
overriding `injectedDomainPluginPacksProvider`. The Pro plugin list remains
separate. A host that omits Project does not need this package.

## Security boundary

The read context's `ProjectStorageScope` is not authorization. The adapter
does not infer identity from route parameters or widgets. The injected
`ProjectPortfolioReadPort` must authorize every query, and the host must
recreate the plugin/context at authentication or tenant/workspace transitions.
The capability string in `PluginMetadata` is descriptive metadata and does
not grant access.

## Validation status

Lifecycle tests are included using the real Alhambra test host. No Flutter
formatter, analyzer, package test, standalone host build or CI result is
claimed in this change; run the package commands after the PR is created.
