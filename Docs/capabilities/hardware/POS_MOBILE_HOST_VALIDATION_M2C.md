# POS mobile host validation M2c

## Purpose

M2 provides the optional Android/iOS camera scanner adapter. This milestone
validates that a real Flutter application host can resolve and compile the
adapter's native plugin integration, rather than relying only on Dart package
tests.

## Reusable host composition

- `examples/commerce_pos_mobile_host/` composes the scanner through the
  existing `POSHardwareAdapters.barcodeScanner` contract.
- The host mounts one preview before capture and starts only after an explicit
  user action.
- The host owns foreground/background transitions. Resume never silently
  reopens the camera.
- Removing the view cancels its stream subscription and disposes its owned
  scanner.
- Printer and cash-drawer ports remain absent; this milestone does not add a
  generic device registry or a second plugin lifecycle.

## Automated validation

The dedicated workflow performs:
1. Flutter dependency resolution, formatting, analysis and widget tests.
2. A generated Android host build with the camera permission declared, minSdk
   set to 23 and the local POS host package injected.
3. A generated iOS simulator build with iOS deployment target 15.5 and
   `NSCameraUsageDescription` configured.

Native builds verify package resolution, plugin registration and compile-time
platform integration. They do not grant camera permission, emulate a reliable
camera feed or prove device behavior.

## Physical-device release gate

Before enabling camera scanning in a production POS profile, record results for
both Android and iOS devices:

- first-use permission grant and denial;
- permanent denial / system-settings recovery;
- successful decode for supported symbologies and exact payload preservation;
- repeated start/stop without duplicate camera sessions;
- app inactive, paused, resumed and detached transitions;
- navigation away during camera startup;
- view disposal and camera resource release;
- device without camera / unsupported capability handling.

Record device model, OS version, Flutter version, adapter revision and test
result. Do not store real customer barcode payloads in test artifacts.

## Explicit non-claims

No physical-device test has been performed by this repository change. Android
and iOS CI builds are compile smoke tests only. Desktop and Web remain later
platform milestones and are not inferred from upstream dependency support.
