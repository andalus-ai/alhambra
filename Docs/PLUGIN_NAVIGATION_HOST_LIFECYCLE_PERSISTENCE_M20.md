# Plugin navigation host lifecycle persistence M20

## Goal

M20 wires the M18 versioned preference store and M19 shared-storage adapter
into the starter host's actual lifecycle.

## Startup and restore

The starter initializes `SharedPrefsKeyValueStore` before starting the plugin
host, wraps it with `KeyValueStorePluginNavigationPreferenceBackend` and
`VersionedPluginNavigationPreferenceStore`, then injects the store into the
host app. After the navigation controller is created, the lifecycle adapter
attempts to restore the last destination. The controller validates the
restored route against its live contribution registry and current host scope.

## Selection and lifecycle persistence

The host lifecycle adapter listens to controller changes, serializes calls to
the controller's existing persistence queue, and persists when the app becomes
inactive, paused or detached. Shell switches rebind the adapter to the new
Home/Admin controller and trigger restoration in that context. Storage errors
are reported through the host callback and do not crash or disable navigation.

## Boundaries

- Only canonical destination paths are stored; query parameters and business
  payloads are excluded by the versioned store.
- Home/Admin preference scopes remain separate; workspace context continues
  to require a trusted workspace ID supplied by the host.
- A saved route never establishes identity, workspace membership or
  authorization. The controller revalidates live plugin ownership/context.
- SharedPreferences is a convenience persistence backend, not a transaction
  manager or encrypted secret store.
- The starter is an example composition; production apps should connect
  workspace context to their authenticated session and choose a backend
  appropriate to their durability/security requirements.

## Validation

The lifecycle coordinator is independently testable with an injected
preference store. Platform persistence remains the responsibility of the
existing `alhambra_data_prefs` adapter and its platform integration tests.
