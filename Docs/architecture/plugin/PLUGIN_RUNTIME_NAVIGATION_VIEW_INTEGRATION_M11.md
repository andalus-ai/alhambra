# Runtime-driven plugin navigation and view integration M11

## Goal

M11 connects the lifecycle-aware navigation registry (M9) to the responsive shell presentation (M10) through a host-owned adapter. The UI package remains runtime-agnostic; the adapter lives in the plugin host starter as an executable reference for application composition roots.

## Flow

1. A compiled plugin registers a NavigationGroup and one or more NavigationContribution entries through PluginContext.ui.navigation.
2. The runtime enforces owner identity and removes both groups and items when the plugin is deactivated.
3. The host's PluginNavigationController listens to the existing NavigationRegistry and projects visible contributions to NavigationSection / NavigationItem for the active NavigationContext (Home, Admin or Workspace).
4. On selection, the adapter resolves the contribution again by stable ID. It does not retain a ViewContribution or widget builder captured when the menu was built.
5. The selected view is looked up from the live view registry immediately before rendering. The adapter checks that the view and navigation entry have the same plugin owner.

## Lifecycle and failure behavior

- A stale menu item clicked after deactivation is ignored and selection is reconciled against the live registry.
- When the selected contribution or its view disappears, the adapter chooses the first remaining compatible view contribution, or clears selection.
- A missing view, owner mismatch, destination without a view, or synchronous view-builder exception produces a safe fallback surface.
- Async work initiated by a view remains the feature's responsibility; this adapter catches synchronous builder failures only.
- Navigation actions are invoked only when the host supplies a BuildContext provider. Prefer a host command/router adapter for complex navigation actions rather than retaining a widget context.
- Context filtering controls presentation only. The destination's owning service/backend remains responsible for tenant, workspace and permission checks.

## Boundaries

- Do not add a second navigation registry or duplicate plugin lifecycle state.
- Do not make alhambra_ui depend on alhambra_plugin_runtime.
- Do not retain plugin widget builders across lifecycle transitions.
- Do not treat a visible navigation entry as authorization.
- The starter uses compiled, host-constructed plugin code; it is not a Dart code sandbox or dynamic downloaded-code executor.

## Verification

From examples/plugin_host_starter:

```sh
flutter pub get
flutter test
flutter analyze
```

The M11 tests cover live projection, Home/Admin/Workspace filtering, selection/view resolution, stale selection after deactivation and missing-view fallback. Run results must be taken from CI for the PR branch; local Flutter execution is not claimed unless actually performed.
