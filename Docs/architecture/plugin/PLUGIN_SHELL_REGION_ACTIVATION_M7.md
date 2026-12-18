# Plugin shell-region activation and host composition M7

## Purpose

M7 closes a gap between the existing plugin runtime and the shell-region
composition contracts. Plugins could previously describe shell-region
contributions in the public API, and the runtime could resolve them, but a
plugin had no supported registration method through `PluginContext`.

This milestone exposes that registration path and makes shell-region
contributions participate in normal plugin cleanup.

## Registration contract

A compiled plugin registers a shell contribution during activation:

```dart
context.ui.shellRegions.register(
  ShellRegionContribution(
    id: 'project.home.overview',
    regionId: ShellRegions.primarySidebar,
    kind: ShellRegionContentKind.view,
    targetViewId: 'project.overview',
    owner: ContributionOwner(id: context.pluginId),
  ),
);
```

The host must define custom regions before activation. Contributions are
rejected when the target region is unknown or explicitly disallows
contributions. A contribution ID already owned by another plugin cannot be
overwritten. The runtime registrar also rejects an owner ID that does not match
the activating plugin.

## Lifecycle guarantees

- Plugin activation registers the contribution in the shared
  `ShellRegionRegistry`.
- Failed activation rolls back the plugin's shell contributions along with
  its other runtime contributions.
- Deactivation removes all shell contributions owned by that plugin.
- Shell region definitions remain host-owned and are not removed when a plugin
  is deactivated.
- The runtime remains the sole owner of registration and lifecycle cleanup;
  this does not add another registry or plugin manager.

## Home and Admin composition

Feature plugins target stable host-defined regions or view IDs; they do not
depend on `HomeShell` or `AdminShell`. The host resolves a region, resolves
its `targetViewId` through the existing view registry, and supplies the
resulting widget to the appropriate Home or Admin content slot.

The same feature view may therefore be composed into either experience. The
runtime package intentionally has no dependency on `alhambra_ui`, and the UI
package does not acquire a dependency on the plugin runtime. The application
composition root is the integration boundary.

## Security and trust boundaries

Shell-region registration is not authorization. The host controls region
definitions and decides which compiled plugins are activated. A region marked
`allowContributions: false` rejects plugin registration. Protected data and
privileged actions must still be authorized by their owning services and
backend; hiding a shell contribution is not an access-control mechanism.

This runtime only activates plugin instances constructed and selected by the
host. It does not execute arbitrary downloaded Dart code.

## Tests

`shell_region_plugin_integration_test.dart` covers:

- plugin activation and registration of a view plus shell-region contribution;
- resolution of the registered contribution through the runtime resolver;
- deactivation cleanup of both the shell contribution and view;
- rejection of contributions to protected regions; and
- rollback after a rejected activation.

Run from the repository root:

```sh
cd packages/alhambra_plugin_runtime
flutter test test/shell_region_plugin_integration_test.dart
flutter analyze
```

## Deferred host-level verification

A full widget integration test that mounts the same runtime-resolved feature
view in both HomeShell and AdminShell belongs in the concrete application
composition root. The runtime intentionally remains Flutter-shell agnostic,
and the UI package intentionally remains runtime agnostic. That test must be
added where both packages are already dependencies, rather than creating a
reverse package dependency to force a cross-layer test.
