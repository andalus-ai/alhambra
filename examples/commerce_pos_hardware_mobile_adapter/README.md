# Commerce POS Mobile Hardware Adapter

Optional Android/iOS camera barcode scanner adapter for the existing Alhambra
POS hardware contracts.

## Scope

- Implements the existing `POSBarcodeScannerPort`.
- Uses `mobile_scanner` 7.5.x with camera auto-start disabled.
- Exposes a preview widget that attaches the camera controller to the host tree.
- Disables the scanner widget's automatic app-lifecycle handling so the host
  exclusively controls pause/resume through the adapter port.
- Starts only when the host explicitly calls `start()`.
- Serializes start, stop and dispose; repeated start/stop calls are idempotent.
- A dispose request fences queued starts immediately and waits behind an in-flight native start before stopping and releasing the controller.
- Maps decoded values and symbology into the existing POS scan event without
  trimming or logging the barcode payload.
- Provides sanitized, stable failure codes for permission denial, unsupported
  devices, an unmounted preview, busy controller and disposal.

This milestone targets Android and iOS only. Although the upstream
`mobile_scanner` package has other platform implementations, this adapter does
not claim desktop or Web support. Those require separate validation and
platform-specific host behavior.

## Host responsibilities

1. Add the package as an optional dependency only in POS app profiles that need
   camera scanning.
2. On iOS, add `NSCameraUsageDescription` to the host app's Info.plist with a
   clear user-facing explanation. Do not add a photo-library permission unless
   the host separately implements gallery import.
3. On Android, the plugin contributes camera permission through manifest
   merging; verify the merged release manifest. The dependency requires
   minSdk 23, compileSdk 34 or later and Java 17.
4. Mount `scanner.preview` in the active POS view before calling
   `scanner.start()`. The camera is not started by constructing the adapter or
   mounting the plugin contribution.
5. Call `stop()` when the scan workflow or app becomes inactive, then call
   `dispose()` when the host releases the adapter.
6. Handle `MobilePOSBarcodeScannerException.code` without exposing raw
   platform error messages to end users or logs.

Example:

```dart
final scanner = MobilePOSBarcodeScanner();

// Render exactly one preview in the active scan view.
Widget buildScannerPreview() => scanner.preview;

// Call after the preview is mounted and the user requests a scan.
Future<void> beginScan() => scanner.start();

// Call when the scan workflow or app becomes inactive.
Future<void> endScan() => scanner.stop();

// Call when the host releases the adapter.
Future<void> releaseScanner() => scanner.dispose();
```

The preview must remain mounted while scanning. If the host removes it, stop
the scanner first. The host owns app lifecycle observation and permission UX.

## Prerequisites and validation

- Flutter 3.29+ and Dart 3.7+; repository packages currently require Dart
  3.13.2 or later.
- Android camera-capable device or emulator with camera passthrough.
- iOS 15.5+ deployment target and a camera-capable device for physical smoke
  testing; simulator camera behavior is not proof of device support.
- Run from this directory:

```sh
flutter pub get
flutter analyze --fatal-infos
flutter test --reporter expanded
```

Unit tests use a fake scanner driver and do not request camera permission.
Physical Android and iOS smoke tests are still required before advertising
production camera support.
