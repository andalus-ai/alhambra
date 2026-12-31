# alhambra_network_connectivity

Optional Flutter adapter implementing
`alhambra_data.ConnectivityMonitor` with `connectivity_plus`.

## Install and compose

```yaml
dependencies:
  alhambra_data:
    path: ../alhambra_data
  alhambra_network_connectivity:
    path: ../alhambra_network_connectivity
```

```dart
import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_network_connectivity/alhambra_network_connectivity.dart';

final ConnectivityMonitor connectivity = ConnectivityPlusMonitor();
// Inject the monitor into the host's connectivity-aware capabilities.
```

The host owns the monitor's lifecycle and must await
`ConnectivityPlusMonitor.dispose()` when it is no longer needed. Disposal
cancels the platform subscription before closing the broadcast status stream.

For deterministic adapter tests or controlled integrations, use the
`ConnectivityPlusMonitor.withSource` constructor with an initial-snapshot
callback and a stream of connectivity result lists. Production hosts should
normally use the default constructor so the adapter binds to the platform
plugin.

## Semantics and limitations

- Maps the upstream connectivity result list to the shared
  `ConnectivityStatus`: an empty/all-`none` list is offline; any other
  result is online.
- `status` is a broadcast stream of subsequent status changes.
  `currentStatus` begins as `unknown` and is updated when the initial
  platform query completes.
- A non-none network interface does not prove that the public internet, DNS,
  a specific API or an authenticated backend is reachable.
- The adapter is advisory. Always handle request timeouts, DNS/TLS failures,
  server errors and captive portals at the transport/application boundary.
- It does not own offline queues, request replay, synchronization, retry
  policy, tenant state or application lifecycle policy.

## Verification

Run `flutter analyze` and `flutter test` from this package directory.
Focused package test: `test/connectivity_plus_monitor_test.dart`. That test
checks contract availability and the in-memory monitor behavior; it explicitly
does not exercise real platform plugin events. The Android emulator integration lane also drives airplane-mode offline and
online transitions and asserts that the native plugin emits both mapped
states. A successful current emulator run is required before claiming native
transition behavior is verified. This remains a link-state check, not an
internet/backend reachability test.
