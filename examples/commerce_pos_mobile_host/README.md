# Commerce POS Mobile Host Composition

A focused Flutter host-side integration example for the optional Android/iOS
camera barcode adapter.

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
  must explicitly start another scan session.
- Permission denial and device errors are mapped to actionable, sanitized UI
  messages; native error strings and barcode payloads are not displayed.
- Removing the host view cancels the scan subscription and disposes the camera
  composition.

The host application must still provide platform configuration:
Android camera permission from plugin manifest merging, and iOS
`NSCameraUsageDescription`. See the adapter's README for minimum platform
requirements and release-manifest checks.

## Run validation

This is a reusable host integration package, not a generated Android/iOS
application shell. Run its widget and composition tests from this directory:

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos
flutter test --reporter expanded
```

Build and physical-device smoke testing must be performed in the consuming POS
application. This package does not claim that a physical Android or iOS device
has been tested.
