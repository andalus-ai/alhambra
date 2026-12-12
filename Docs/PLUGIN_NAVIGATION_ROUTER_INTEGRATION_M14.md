# Plugin navigation Router integration M14

## Scope

M14 completes the host-side Router integration for the M12 URL contract and
M13 workspace lifecycle. The plugin host starter now uses
`MaterialApp.router`, `PluginNavigationRouteInformationParser` and
`PluginNavigationRouterDelegate`.

The router delegate belongs to the application host. It does not add Router,
plugin runtime or persistence dependencies to `alhambra_ui`.

## Route synchronization

- The delegate exposes the selected live contribution as
  `currentConfiguration`.
- Controller selection changes notify the delegate; Flutter's Router then
  reports the updated route through its RouteInformationProvider.
- Incoming locations are passed to `restoreLocation`, which checks shell
  context, active workspace, contribution existence, owner and visibility.
- Restoring a route is read-only. It never dispatches a plugin command/action.
- The parser supports a host-provided initial location for the platform root
  route while preserving canonical plugin deep links.
- The starter switches between Home and Admin controllers; the delegate
  rebinds to the new controller and reports the matching context URL.

Flutter's RouteInformationProvider owns browser URL/history integration.
Back/forward events are delivered to the Router and applied through
`setNewRoutePath`; the delegate does not implement a parallel history stack.
The consuming host remains responsible for configuring platform route
information and deployment URL rewrites.

## Unavailable destinations

A syntactically valid URL may refer to a plugin that is not installed, active,
visible in the current context or owned by the expected plugin. Such a route is
kept as the current requested location and rendered through the host's
unavailable-destination builder. It does not fall through to a different
plugin or execute an action.

When a plugin is removed while selected, the controller selects a valid
fallback when one exists. If no destination remains, the delegate retains the
last route as unavailable so the URL does not silently point at an empty shell.
A later valid route from browser history can restore normally.

## Workspace and authorization boundary

The URL workspace segment must match the workspace already established by the
trusted host session. A deep link, browser history entry or persisted
preference cannot switch workspace membership. Hosts should update the
controller only after their authenticated membership layer accepts a switch.

Navigation visibility, plugin ownership and route validity are not
authorization. Protected operations must still be authorized by the owning
backend for the active principal, tenant and workspace.

## Validation

The host starter tests cover live route restoration, wrong-context fallback,
unknown plugin destinations, plugin deactivation recovery and controller
rebinding. Flutter CI is required to validate the complete SDK matrix; this
document does not imply a local test run.
