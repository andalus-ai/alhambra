# Native adapter verification M10

**Status:** implementation and CI wiring added; native CI results are pending.
This milestone does not certify Android connectivity behavior or expand any
platform support claim.

## Scope delivered

### Connectivity adapter contract tests

`ConnectivityPlusMonitor.withSource` provides an injectable initial snapshot
and connectivity-change stream. The production constructor continues to bind
to the real `connectivity_plus` plugin.

The focused package tests now cover:

- Empty and all-`none` results mapping to offline; any active interface
  mapping to online.
- Duplicate mapped-state suppression.
- Event ordering: a delayed initial snapshot cannot overwrite a newer event.
- Broadcast contract and cancellation of the upstream subscription.
- Idempotent asynchronous disposal.

The monitor now awaits cancellation before closing its status stream. Hosts
should await `dispose()`.

### Android native plugin smoke lane

The device-backed test is
`.github/integration_tests/alhambra_network_connectivity/connectivity_android_test.dart`.
The Flutter SDK compatibility workflow generates a temporary Android host and
runs it on an API 35 emulator for Flutter 3.50.1 and stable.

The test verifies that the real Android plugin is registered, returns an
initial connectivity snapshot, and can be disposed. It intentionally does not
toggle Wi-Fi/mobile state, so it does not establish delivery of connectivity
change events under a controlled network transition.

### Existing adapter vertical slices

The same workflow retains the SharedPreferences and local-file Android
emulator jobs. SharedPreferences Android API 35 evidence is already recorded
in workflow run `48914701838`. The local-file lane still requires a current
successful job result before it can be called verified.

## CI and evidence requirements

- Package analyze and unit tests run across the configured Flutter matrix.
- Android plugin smoke jobs run only for Flutter 3.50.1 and stable on API 35.
- Workflow definitions and integration-test source are implementation
  evidence, not successful native execution evidence.
- Record exact workflow run, job, Flutter/Dart version, Android API image and
  result before promoting the Android connectivity status to verified.
- iOS and other platforms remain unverified; no platform support expansion is
  claimed here.

## Remaining gates

1. Observe successful current CI jobs for connectivity and local-file Android
   emulator tests.
2. Add a controlled Android network-transition test that verifies emitted
   offline/online events and cleanup without relying on a public endpoint.
3. Decide whether an iOS connectivity lane is warranted after checking the
   resolved plugin version and available macOS runner constraints.
4. Keep host adoption separate: a real consuming host must still demonstrate
   correct construction, ownership and awaited disposal.

## Non-goals

- No public domain contract or connectivity status enum change.
- No internet-reachability probe, offline queue, request retry or sync policy.
- No claim that a connected interface guarantees DNS, internet or backend
  availability.
- No claim of iOS or production readiness.
