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

Use the bottom navigation to switch between Home and Admin. The same
runtime-resolved Greeting Plugin view is mounted in both shells. The feature
plugin itself imports neither shell package nor shell preset; only the host
composition root depends on `alhambra_ui`.

## What it demonstrates

- A host-owned plugin instance implementing `AlhambraPlugin`.
- Stable plugin metadata and an owner ID.
- Registration of a command, workbench view, settings page and shell-region
  contribution through `PluginContext`.
- Startup through `PluginStartupCoordinator` delegated by
  `PluginHostLifecycle`.
- Resolution of the shell contribution to its registered view, then
  composition of that view into HomeShell and AdminShell.
- Deactivation cleanup of plugin-owned contributions.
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
