# POS mobile device release gate M2e

## Purpose

Define a repeatable, evidence-based release gate for the optional POS camera
barcode scanner on physical Android and iOS devices. This is a test protocol,
not a claim that devices have already been tested.

## Preconditions

- Use a dedicated test build and non-production account/data.
- Confirm the host explicitly injects `POSMobileHardwareComposition`.
- Confirm the consuming app has the Android CAMERA permission and a truthful
  iOS `NSCameraUsageDescription`.
- Use non-customer test labels. Never attach real customer barcode payloads,
  camera frames, access tokens or personal data to the evidence.
- Record the exact Alhambra commit, adapter version, Flutter/Dart versions,
  device model and OS build.

## Test matrix

Run each applicable case on at least one supported physical Android device and
one supported physical iPhone. Repeat on the oldest supported OS/device tier
before widening rollout.

| ID | Scenario | Expected result |
|---|---|---|
| PERM-01 | Fresh install, grant camera permission | Preview starts only after explicit Start; a valid test barcode emits once. |
| PERM-02 | Fresh install, deny permission | No preview/capture; sanitized explanation; app remains usable. |
| PERM-03 | Deny, then grant in system settings | Returning to app does not auto-start; explicit Start works. |
| PERM-04 | Permanently denied / restricted permission | Actionable settings guidance; no retry loop or repeated prompt. |
| PERM-05 | Revoke permission while app is backgrounded | No auto-start on return; explicit Start revalidates access and shows denial guidance if unavailable. |
| PERM-06 | Restore permission after PERM-05 | No auto-start; a fresh explicit Start succeeds. |
| SCAN-01 | Scan supported 1D and 2D test labels | Exact raw payload and format are delivered; empty values are ignored. |
| SCAN-02 | Hold same label in view / repeated detections | Host applies its intended duplicate policy; no accidental duplicate order submission. |
| LIFE-01 | Background while actively scanning | Capture stops and camera resource is released. |
| LIFE-02 | Background while permission/start is pending | Late startup cannot reactivate capture; host remains paused. |
| LIFE-03 | Resume from background | Camera stays stopped until user explicitly starts again. |
| LIFE-04 | Repeated inactive/paused/resumed transitions | No duplicate sessions, stale subscriptions or crashes. |
| LIFE-05 | Navigate away during startup and during scanning | Subscription and scanner are disposed; no later UI updates. |
| LIFE-06 | Re-enter scanner view repeatedly | Exactly one preview/session is active at a time. |
| INT-01 | Another app takes the camera during scanning | No stale active UI; session is released where possible; sanitized recovery guidance. |
| INT-02 | OS camera interruption (call, lock/unlock, privacy control) | No crash or false active state; explicit restart required. |
| ERR-01 | Camera already in use by another app | Safe error state; no crash or sensitive native error leakage. |
| ERR-02 | Device has no usable camera / camera unavailable | Clear unsupported/unavailable state; POS remains usable. |
| ERR-03 | Rotate / lock / unlock / interrupt with a call | Lifecycle behavior is safe; explicit restart required where capture stopped. |
| ERR-04 | Camera becomes unavailable during an active scan | Host does not continue presenting a healthy scan session. |
| REC-01 | Recover after interruption | Fresh explicit Start succeeds, or host clearly instructs operator to reopen if teardown failed. |

For SCAN-02, validate the product workflow's idempotency separately: scanner
transport may legitimately emit repeated detections. The adapter must not
silently impose order-level business deduplication.

## Evidence capture

Use one record per device and test session in
`POS_MOBILE_DEVICE_TEST_RECORD_TEMPLATE_M2E.md`. Attach only redacted
screenshots or short recordings that contain no customer data. Record failures
with reproduction steps and sanitized logs.

Suggested Android metadata commands:

```sh
adb shell getprop ro.product.manufacturer
adb shell getprop ro.product.model
adb shell getprop ro.build.version.release
adb shell getprop ro.build.version.sdk
flutter --version
```

Suggested iOS metadata: Settings > General > About for model/iOS version, and
Xcode > Window > Devices and Simulators for the device OS build. Record
`flutter --version` from the build machine.

## Release decision

- **Pass:** every mandatory case passes on both platforms, evidence is attached,
  and no unresolved critical/high severity defect remains.
- **Conditional:** only explicitly approved, non-critical cases are deferred,
  with an owner, mitigation and expiry date.
- **Fail / hold:** permission handling, barcode correctness, lifecycle cleanup,
  camera resource release or host stability fails on either platform.

A CI Android APK or iOS simulator build is compile evidence only. It does not
satisfy any physical-device test case. Do not mark the mobile release gate
complete until the records are reviewed and signed off.

## Ownership

- POS host: permission rationale, user action, foreground/background policy,
  user-facing recovery and business-level duplicate/order policy.
- Mobile adapter: native camera integration, scan event mapping, serialized
  start/stop/dispose and sanitized adapter errors.
- Product/Order: barcode interpretation and order idempotency.
- Release owner: device coverage, evidence retention and go/no-go decision.

Desktop and Web remain out of scope until Android and iOS have passed this gate.
