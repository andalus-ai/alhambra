# Home and Admin plugin host composition M8

## Outcome

The plugin host starter now composes one activated feature plugin into both
`HomeShell` and `AdminShell`. Switching the host navigation changes the
experience preset; it does not reload or re-register the plugin.

## Composition path

1. The host constructs the trusted compiled `GreetingPlugin`.
2. `PluginHostLifecycle` starts the runtime and activates the plugin.
3. The plugin registers a workbench view and a shell-region contribution
   targeting that view.
4. The host resolves the primary-sidebar region using
   `runtime.shellRegionResolver`.
5. The host resolves `targetViewId` through the existing view registry and
   invokes its builder.
6. The same view widget is supplied to Home's primary content slot or Admin's
   overview slot.

The feature plugin imports the plugin API only. It has no dependency on
`alhambra_ui`, `HomeShell`, or `AdminShell`. Only the application composition
root depends on both runtime and UI packages.

## Validation

The starter test suite now verifies:

- command, view, settings and shell-region registration;
- idempotent activation and cleanup on deactivation;
- the same plugin-owned view renders inside HomeShell and AdminShell; and
- shell-region contributions are removed when the plugin is deactivated.

A dedicated `.github/workflows/plugin-host-starter.yml` runs formatting,
analysis and Flutter tests for the starter whenever it or its relevant
foundation packages change.

## Trust and authorization

This example activates a host-constructed compiled plugin. It is not a
sandboxed downloaded-code plugin system. Shell-region composition is not
authorization: privileged data and operations must still be checked by the
owning service/backend. The host must construct navigation and available
contributions from trusted policy.
