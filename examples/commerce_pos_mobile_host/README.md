# Commerce POS Mobile Host Composition

A focused host-side integration package for the optional Android/iOS camera
barcode adapter.

## Composition

The host explicitly constructs `POSMobileHardwareComposition` and injects its
existing `POSHardwareAdapters` into the POS/plugin composition root:

```dart
final mobileHardware = POSMobileHardwareComposition();
final adapters = mobileHardware.adapters;

// Pass adapters to the existing POS host/plugin composition.
// Other devices remain absent unless the host explicitly supplies them.
```

The composition implements only the existing `POSBarcodeScannerPort`.
Receipt-printer and cash-drawer ports remain null; no new device registry or
plugin lifecycle system is introduced.

## Lifecycle and permission policy

- The host view mounts exactly one preview before the user can start scanning.
- Camera permission is requested only after the user taps **Start scanning**.
- The host view observes Flutter app lifecycle and stops capture when the app
  becomes inactive, hidden, paused or detached.
- Returning to the foreground does not automatically resume capture. The user
  must explicitly start another scan session. If startup is still waiting on a
  permission dialog or native initialization when the app backgrounds, the host
  stops the scanner rather than reporting a stale active state. A lifecycle
  generation also fences a pause/resume round trip while native startup is
  pending; a boolean foreground check alone is insufficient.
- Permission denial and device errors are mapped to actionable, sanitized UI
  messages; native error strings and barcode payloads are not displayed.
- A scan-stream error ends the current session. The host stops the captured
  scanner before showing recovery; a fresh Start action is required. If stop
  fails, the host asks the operator to close and reopen the scanner rather than
  claiming it is idle.
- Removing the host view cancels the scan subscription and disposes the camera
  composition.
- If the host replaces its hardware composition while camera startup is pending, callbacks from the old composition are fenced. The old scanner is stopped/disposed; it cannot mark the new composition as scanning or stop the new scanner.

## Native host smoke builds

`tool/smoke_host_main.dart` is used by CI to build a temporary native Flutter
application against this package and the mobile adapter. CI compiles an Android
debug APK and an iOS simulator build, and verifies the camera permission
declarations can be applied to each generated host.

These builds validate native plugin registration and compilation; they do not
simulate camera hardware or grant runtime permissions.

For a consuming app:
- Android: verify the merged release manifest contains
  `android.permission.CAMERA`; the dependency requires minSdk 23,
  compileSdk 34+ and Java 17.
- iOS: set `NSCameraUsageDescription` with an accurate user-facing rationale
  and use iOS 15.5+.
- Exercise permission grant/denial, scan start/stop, background/foreground,
  repeated lifecycle transitions and resource cleanup on physical devices.

## Run validation

From this directory:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze --fatal-infos
flutter test --reporter expanded
```

The native build workflow runs on GitHub Actions. Physical Android/iOS device
tests remain a release gate and are not claimed by this package. Follow the
[device release gate](../../Docs/capabilities/hardware/POS_MOBILE_DEVICE_RELEASE_GATE_M2E.md)
and record each device session with the [test record template](../../Docs/capabilities/hardware/POS_MOBILE_DEVICE_TEST_RECORD_TEMPLATE_M2E.md).

## Flutter UI dependency

This host targets Flutter 3.50+ and uses the standalone `material_ui` package for Material widgets. The optional camera adapter depends only on Flutter's widget layer and does not add a Material UI dependency to the POS hardware contract.
