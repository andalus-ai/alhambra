# Plugin navigation state lifecycle M13

## Scope

M13 adds workspace-scoped selection lifecycle and an injected host persistence
port to the plugin-host starter. It does not add persistence dependencies to
Alhambra UI, the plugin API or the plugin runtime.

## Workspace switching

`PluginNavigationController.switchWorkspace` is callable only for a
Workspace-context controller. The host must call it only after its trusted
session/membership layer accepts the workspace switch. It clears the previous
selection and presentation query state. A URL cannot change the active
workspace; `restoreLocation` continues to require the URL workspace to
match the controller's current trusted scope.

Hosts should scope controllers to the shell/workspace lifecycle and dispose
them when that scope ends. Recreate or switch the controller only after the
host's workspace transition has been accepted.

## Preference persistence

`PluginNavigationPreferenceStore` is an injected host port with read,
write and remove operations. The included memory implementation is a test and
example adapter only; it is not durable storage.

`persistSelection` stores only the canonical destination path (context,
plugin ID, contribution ID and workspace ID). It intentionally drops query
parameters, which may contain transient or sensitive presentation state.
`restoreSavedSelection` reads the preference and revalidates it against
the live contribution registry and active workspace. Missing, malformed,
deactivated, wrong-owner and wrong-workspace destinations are not restored.

The preference key is versioned and partitioned by navigation context and,
for Workspace, by the active workspace ID. Hosts may implement the port with
their preferred storage package and retention policy.

## Browser history and routing boundary

M12 provides a `RouteInformationParser` and canonical URLs. The consuming
application still owns `MaterialApp.router`, its `RouterDelegate` /
`RouteInformationProvider`, and browser back/forward history policy.
M13 does not claim that the starter automatically pushes browser history or
persists preferences on every selection. A host should synchronize router
state from `currentUri` and call `restoreLocation` for incoming
router locations without dispatching plugin commands.

## Security and recovery

- Workspace identity comes from trusted host session state, not a route or
  preference.
- Persisted navigation is a convenience, not authorization or membership.
- Query state is excluded from preference persistence.
- Every restored destination is checked against the current live registry,
  owner and context.
- Backends remain responsible for tenant, principal, membership and permission
  checks on every protected operation.
