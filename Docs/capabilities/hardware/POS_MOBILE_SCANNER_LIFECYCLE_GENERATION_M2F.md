# POS mobile scanner lifecycle generation fencing M2f

## Problem

M2d guarded asynchronous camera startup with a foreground boolean. That
handles a start completing while the app is still backgrounded, but it misses
a fast pause/resume round trip: the foreground boolean is true again by the
time the native start future completes.

In that ordering, the lifecycle-triggered stop may already be queued behind
the native start. The host could then publish a stale "Scanning" state even
though the queued stop subsequently releases the camera.

## Change

- Add a monotonically increasing lifecycle generation to the POS mobile host.
- Capture the generation when a user initiates scanner startup.
- Increment it on every non-resumed lifecycle state.
- Treat any generation change during startup as cancellation, even if the app
  has resumed by the time native startup completes.
- Stop the scanner before publishing the paused state. Resume remains explicit
  and requires a fresh user action.
- Add a deterministic widget regression test that pauses and resumes while a
  fake native start is gated.

The generation is a local race fence, not a permission token, authorization
signal or replacement for adapter-level serialized start/stop/dispose.

## Validation boundary

The test belongs to the existing `Commerce POS Mobile Host` workflow, which
runs formatting, analysis, widget tests, Android debug APK compilation and iOS
simulator compilation. Those checks must be observed on the PR before claiming
they pass.

This change does not establish physical camera behavior, runtime permission
handling or real-device lifecycle behavior. The M2e Android/iOS physical-device
release gate remains mandatory.

## Ownership

The host owns lifecycle observation and explicit user restart. The mobile
adapter continues to serialize camera operations and own native resource
release. No new plugin manager, device registry, permission framework or
runtime dependency is introduced.
