# Deep-link and workspace-aware plugin navigation M12

## Scope

M12 adds a stable route contract and safe command dispatch to the host-side
plugin navigation adapter. It is additive: existing Home/Admin/Workspace
contributions remain valid, and `alhambra_ui` remains independent of the
plugin runtime.

## Canonical route contract

- Home: `/home/plugins/{pluginId}/{contributionId}`
- Admin: `/admin/plugins/{pluginId}/{contributionId}`
- Workspace: `/workspaces/{workspaceId}/plugins/{pluginId}/{contributionId}`

Path segments are URI-encoded by the codec. Optional query parameters may
carry non-sensitive presentation state such as a selected tab or sort order.
Do not put credentials, authorization claims, private business records or
arbitrary plugin payloads in a URL.

`PluginNavigationLocationCodec` parses and encodes locations, and
`PluginNavigationRouteInformationParser` adapts that contract to Flutter's
Router API. The controller also exposes each contribution's canonical route
through `NavigationItem.route`, exposes the selected `currentUri`, and
supports explicit `restoreLocation(uri)`.

## Workspace isolation

Workspace routes always include a workspace identifier. The host controller
accepts a route only when its context and workspace ID match the active host
scope and the referenced contribution is still registered under the stated
plugin owner. A URL cannot switch the active workspace or establish membership.
The host must establish the active workspace from trusted session state and
the backend must authorize every workspace operation.

## Command-backed navigation

A contribution can declare `commandId` instead of an inline `action`.
The controller checks that the command exists and that its registered owner
matches the navigation contribution owner before executing it. A contribution
cannot declare both fields. After asynchronous execution, the controller
re-reads the live navigation registry before updating selection.

Deep-link restoration is deliberately read-only: it selects a live destination
but does not execute its command or action. This prevents opening a shared URL
from replaying a side effect.

## State and recovery boundaries

- The URI is the portable route/state representation; this milestone does not
  add a persistence database or claim durable local preference storage.
- Hosts can persist the URI using their own router/session preference adapter.
  Persist only allow-listed, non-sensitive query state.
- Unknown, malformed, deactivated, owner-mismatched or wrong-workspace routes
  are rejected by the codec/controller rather than guessed or redirected to
  another plugin.
- The controller continues to reconcile selection when plugin contributions
  are removed. A host should show its own not-found/unavailable route surface
  when `restoreLocation` returns false.
- Command ownership prevents cross-plugin command substitution; it is not
  tenant isolation, authentication or authorization.

## Verification

From the repository root:

```sh
cd packages/alhambra_plugin_api
flutter test
flutter analyze

cd ../alhambra_plugin_runtime
flutter test
flutter analyze

cd ../../examples/plugin_host_starter
flutter test
flutter analyze
```

The M12 tests cover Home/Admin/Workspace route round-trips, malformed route
rejection, Flutter Router parsing/restoration, active-workspace matching,
command owner lookup/cleanup, command-backed navigation and cross-plugin
command rejection. CI results are authoritative; no local Flutter pass is
claimed unless executed.
