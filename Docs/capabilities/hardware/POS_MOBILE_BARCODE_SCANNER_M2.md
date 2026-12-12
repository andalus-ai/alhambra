# POS mobile camera barcode scanner M2

## Status

The repository now contains an optional Android/iOS reference adapter for the
existing POS scanner port. It is not a claim of production device certification:
physical Android and iOS smoke tests remain required.

## Package boundary

- Contract: `examples/commerce_pos_hardware_plugin/`
- Mobile implementation: `examples/commerce_pos_hardware_mobile_adapter/`
- Camera engine: `mobile_scanner` 7.5.x
- Host selects the adapter only in POS profiles that need camera scanning.
- Desktop and Web remain separate follow-up adapter milestones.

The adapter does not add dependencies to Alhambra UI, plugin API/runtime or
non-POS profiles.

## Lifecycle

1. Constructing the adapter creates a controller with `autoStart: false`.
2. Mount `scanner.preview` in the active scan view.
3. Start capture only from an explicit host/user workflow action.
4. Stop capture when the scan workflow or app becomes inactive.
5. Dispose the adapter when the host releases it.

The preview disables the upstream widget's automatic lifecycle handling. The
host is the single owner of pause/resume decisions; do not add a second lifecycle
observer inside the adapter.

Start, stop and dispose calls are serialized. Repeated start/stop calls are
idempotent. The preview must be attached before start; an unattached preview is
reported as a stable `previewNotMounted` failure.

The host owns app lifecycle observation, when to initiate the permission
request, the explanatory permission rationale and recovery UX. The platform
plugin handles the operating-system camera permission request when start is
explicitly invoked.

## Data and failure handling

- Barcode values are preserved byte-for-byte at the string level; leading and
  trailing whitespace is not normalized.
- Empty/null readings are ignored.
- Scan timestamps come from an injectable clock.
- No camera frames or barcode values are logged or persisted by this adapter.
- Platform exceptions are translated to stable codes and raw native messages
  are not exposed through the adapter exception.

## Platform configuration

- Android: the plugin declares camera permission through manifest merging;
  verify the merged release manifest. The dependency requires minSdk 23,
  compileSdk 34 or later and Java 17.
- iOS: host app must set `NSCameraUsageDescription`. The selected
  `mobile_scanner` version requires iOS 15.5 or later.
- Do not add photo-library permission for camera-only scanning.
- The adapter package is scoped to Android/iOS even though the upstream
  dependency has additional platform implementations.

## Validation

Run in `examples/commerce_pos_hardware_mobile_adapter/`:

```sh
flutter pub get
flutter analyze --fatal-infos
flutter test --reporter expanded
```

The unit tests use a fake driver and do not request camera permission. The
workflow also analyzes/tests the existing POS contract package. Before
advertising camera support, build the host app for Android and iOS and complete
physical-device smoke tests for permission denial/grant, scanning, background
and foreground transitions, repeated start/stop and disposal.

## Next milestones

- M2b: host composition sample and real Android/iOS build/device evidence.
- M3: desktop evaluation and separately validated adapters.
- M4: Web evaluation and browser permission/capability handling.
- M5: printer and cash-drawer adapters by validated device/transport.
