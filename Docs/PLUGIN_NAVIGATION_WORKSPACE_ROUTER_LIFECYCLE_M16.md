# Plugin navigation workspace and Router lifecycle M16

## Problem addressed

A workspace switch clears the controller's selected contribution. Before M16,
the Router delegate interpreted that null selection as plugin deactivation and
retained the previous route as an unavailable destination. This could leave a
workspace-A URL visible while the trusted host had already switched to
workspace B.

## Workspace transition behavior

- `switchWorkspace` remains restricted to Workspace-context controllers and
  must be called only after trusted host authentication/membership accepts the
  new workspace.
- After changing scope, the controller reconciles selection against the live
  runtime registry and selects a valid destination in the new scope when one
  exists.
- The controller emits a change even when the same contribution ID remains
  selected, because its canonical URL has changed with the workspace ID.
- The Router delegate tracks the active controller context and workspace ID.
  A trusted scope transition clears stale unavailable/last-known route state
  instead of carrying a route from the prior workspace into the new one.

## Browser history and stale entries

Browser back/forward is delivered by Flutter's RouteInformationProvider and
applied through `setNewRoutePath`. Restoring an entry for a different
workspace does not mutate the trusted controller scope. It remains an
unavailable route until the host changes workspace through its authenticated
session flow. A route matching the current workspace restores normally.

Plugin deactivation remains distinct from a workspace transition: if the
selected plugin disappears without a scope change, the delegate preserves the
last route as unavailable when no valid fallback exists.

## Verification

The plugin host starter tests cover:

- switching from workspace A to B updates the canonical route even when the
  same contribution remains selected;
- a stale browser-history entry for A is unavailable while the trusted scope
  remains B;
- a valid route for B restores normally;
- workspace route restoration and existing plugin deactivation behavior.

Run from `examples/plugin_host_starter`:

```sh
flutter test
flutter analyze
```

CI is authoritative. No local SDK test result is claimed unless executed.
