# Cross-platform navigation preference verification M21

## Scope

M21 adds a repeatable browser execution lane for the existing
`alhambra_data_prefs` adapter contract, alongside the Dart VM test lane.
This verifies that the package's SharedPreferences-backed `KeyValueStore`
adapter can execute through Flutter's web test platform as well as the VM
mock implementation.

## CI coverage

The `.github/workflows/alhambra-data-prefs.yml` workflow runs when the shared
data contract, preferences adapter, or workflow changes:

- Dart VM: dependency resolution, formatting, static analysis and adapter tests.
- Chrome: runs the same adapter test suite through Flutter's browser test
  platform, exercising the web SharedPreferences implementation.

## What this does not prove

- The Chrome test uses the plugin's test environment; it is not a browser
  refresh/restart test against a deployed application.
- The VM lane uses mocked SharedPreferences and does not prove native disk
  durability.
- Android's device integration test remains a separate emulator/device check.
- iOS, macOS, Windows and Linux native persistence are not certified by these
  two jobs. Add device-level integration lanes before advertising those
  guarantees.
- The plugin-host starter is not declared web-ready by this milestone. Its
  current `main.dart` imports `dart:io` for `Directory` and must be addressed
  separately before adding a web build gate.

## Navigation safety

Persisted destinations remain convenience state only. Restore through the live
controller and trusted host scope; never use a stored route as identity,
workspace membership or authorization. Keep query parameters and business
payloads out of the persisted value. A storage error must not prevent the host
from rendering or navigating.

## Follow-up

A later host-lifecycle milestone should integrate M20's unmerged lifecycle
coordinator only after rebasing/review, then add real app restart/refresh
coverage and platform-specific integration tests. Do not infer cross-platform
durability from codec, mock or browser unit tests alone.
