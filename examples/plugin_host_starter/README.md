# Alhambra Plugin Host Starter

A minimal Flutter host showing how an application constructs a trusted compiled
plugin, activates it through `PluginHostLifecycle`, and composes its feature
view into both reusable Home and Admin experiences.

## Run

From this directory:

```sh
flutter pub get
flutter run
```

Run the tests:

```sh
flutter test
```

Use the bottom navigation to switch between Home and Admin. The Greeting and
Gantt plugins contribute navigation entries; the host projects those entries
into the active shell and resolves their views from the live runtime registry
when selected. Both plugins are available in both shells. The feature
plugin itself imports neither shell package nor shell preset; only the host
composition root depends on `alhambra_ui`.

## What it demonstrates

- Host-owned compiled plugin instances implementing `AlhambraPlugin`.
- KY Gantt composed as an optional feature plugin using the same Alhambra plugin API and runtime (no second plugin manager).
- Host-injected Gantt schedule reader and project summaries, scoped inside the contributed view with Riverpod overrides.
- Gantt chart and dashboard navigation contributions registered and cleaned up by plugin owner.
- Gantt host adapter imports only the stable `ky_gantt.dart` and `ky_gantt_ui.dart` public libraries, never internal screen paths.
- Stable plugin metadata and an owner ID.
- Registration of a command, workbench view, settings page and shell-region contribution through `PluginContext`.
- Startup through `PluginStartupCoordinator` delegated by `PluginHostLifecycle`.
- Registration of a grouped navigation contribution with Home/Admin context visibility.
- Host-side projection to shell navigation sections and fresh view lookup on selection, including safe fallback after plugin deactivation.
- Deactivation cleanup of plugin-owned navigation and view contributions.
- Home/Admin/Workspace context filtering and stale navigation selection tests.
- Canonical deep-link URLs, Flutter Router parsing/restoration and active-workspace route fencing.
- Trusted workspace switching with selection reset and injected, workspace-partitioned navigation preference storage.
- Preference restoration revalidates the live plugin owner and drops query state; the memory store is test/example-only.
- Preference writes are serialized per controller, and stale asynchronous restores are discarded after a selection/workspace change (M17).
- A versioned preference wrapper adds namespacing, schema-v2 envelopes, legacy-path migration and forward-compatible fail-closed reads (M18).
- A host adapter bridges the shared `alhambra_data` `KeyValueStore` contract to navigation preferences; the starter composes the existing cross-platform `alhambra_data_prefs` implementation without coupling plugin API/runtime/UI to storage (M19).
- The starter restores the last valid destination after controller creation and persists selection changes plus inactive/paused/detached lifecycle transitions; shell switches rebind and restore the matching Home/Admin preference scope (M20).
- A working `MaterialApp.router` integration with route synchronization, browser history through Flutter's RouteInformationProvider, and unavailable-plugin recovery.
- Owner-checked command-backed navigation; restoring a deep link never executes plugin commands or actions.
- Graceful plugin deactivation before host resource disposal.

## Trust boundary

The host imports and constructs the plugin implementation. This is a compiled,
trusted-code example; it does not download, dynamically execute or sandbox
plugin code. Capability compatibility checks are not authorization grants.

Shell-region contribution controls composition only. The host must authorize
privileged operations at the owning service/backend; hiding a widget is not
access control. Production hosts should stop accepting new work and drain
in-flight operations before shutdown. Flutter's detached callback is
best-effort; service hosts should use their process supervisor and enforce a
termination deadline.

See [M12 deep-link and workspace navigation](../../Docs/PLUGIN_DEEP_LINK_AND_WORKSPACE_NAVIGATION_M12.md) for the route contract, host integration boundary and security limitations.

## Navigation route compatibility

The host may configure bounded, one-step aliases for retired plugin destination IDs. See [Plugin navigation route migration and recovery M15](../../Docs/PLUGIN_NAVIGATION_ROUTE_MIGRATION_M15.md). Aliases preserve context and workspace scope but never replace live plugin ownership or backend authorization checks.
See [M12 deep-link and workspace navigation](../../Docs/PLUGIN_DEEP_LINK_AND_WORKSPACE_NAVIGATION_M12.md), [M13 navigation state lifecycle](../../Docs/PLUGIN_NAVIGATION_STATE_LIFECYCLE_M13.md), [M14 Router integration](../../Docs/PLUGIN_NAVIGATION_ROUTER_INTEGRATION_M14.md) and [M15 route migration](../../Docs/PLUGIN_NAVIGATION_ROUTE_MIGRATION_M15.md) for the route contract, host integration boundary and security limitations.

Workspace route transitions and browser-history scope fencing are documented in [M16](../../Docs/PLUGIN_NAVIGATION_WORKSPACE_ROUTER_LIFECYCLE_M16.md).

## Gantt public API boundary M18

The host adapter imports schedule contracts from `package:ky_gantt/ky_gantt.dart`
and contributed screens from `package:ky_gantt/ky_gantt_ui.dart`. Do not import
`lib/src`, `gantt/screens/`, or other implementation paths from a product
host. This keeps host integration stable when Gantt reorganizes its internal
directory layout.

See [Gantt public UI boundary M18](../../Docs/GANTT_PUBLIC_UI_HOST_BOUNDARY_M18.md).

## Navigation preference storage (M19)

The host owns the concrete storage choice. The starter exposes an adapter from
Alhambra's shared `KeyValueStore` contract to the navigation preference
backend, then wraps it with the M18 versioned codec:

```dart
final keyValueStore = await SharedPrefsKeyValueStore.create();
final backend = KeyValueStorePluginNavigationPreferenceBackend(keyValueStore);
final preferences = VersionedPluginNavigationPreferenceStore(backend);
```

Import `alhambra_data_prefs` for the SharedPreferences-backed implementation,
or pass another `KeyValueStore` backed by the product's existing database.
The navigation codec stores only canonical destination paths. It does not
make SharedPreferences transactional or encrypted, and it does not establish
workspace membership or authorization. The host must still restore through
the live navigation controller and trusted session scope.


See [M20 host lifecycle persistence](../../Docs/PLUGIN_NAVIGATION_HOST_LIFECYCLE_PERSISTENCE_M20.md) for startup, restoration, shell-transition and failure-handling behavior. The starter reports storage failures without crashing navigation; production hosts should connect scope and lifecycle to their authenticated session.


## Platform-neutral compiled host (M22)

The starter constructs trusted compiled plugin descriptors with an opaque
`directoryPath`; it does not need filesystem discovery to activate those
plugins. Filesystem scanning is an optional IO-platform adapter. Web hosts use
a compiled plugin bundle and must not attempt to enumerate host directories or
execute downloaded Dart code. The existing Plugin Host Starter CI workflow
includes a Flutter web release-build gate; passing that gate is required
before describing the complete starter dependency graph as web-compatible.


## Platform support

The starter has a Flutter Web build target using the committed `web/` bootstrap scaffold. Web compilation is a compile-time compatibility check only; it does not certify browser refresh recovery, durable preferences, or native device integrations. Filesystem plugin discovery is native-only. Web hosts activate explicitly compiled, trusted plugin manifests.

## Optional Gantt activity reader (M29)

The Gantt plugin constructor accepts an optional `GanttScheduleActivityReader`
and injects it into the contributed view's Riverpod scope. A reader that also
implements `GanttScheduleActivityPageReader` enables cursor pagination; a
single-page reader remains compatible. Omitting the reader leaves the activity
source explicitly unavailable.

The example test uses a fake paginated reader only to verify provider wiring.
It is not a production audit-log adapter and does not implement trusted
tenant/principal authorization, cursor signing, snapshot retention, or durable
storage. Production hosts must supply those guarantees and test them against
their real service and database. See
[M29 host activity-reader audit](../../Docs/GANTT_HOST_ACTIVITY_READER_INTEGRATION_M29.md).
