# POS mobile scanner stream failure recovery M2j

## Problem

The host previously changed its visible state when the scanner stream emitted an
error, but it did not stop the camera adapter. The adapter could therefore
remain internally marked as running. A subsequent explicit Start action could
become a no-op while the host incorrectly displayed an active scan session.

## Change

- Capture the scanner instance alongside each stream subscription so a stale
  callback can never operate on a replacement composition.
- On a stream error, invalidate any pending start by advancing the existing
  lifecycle generation.
- Stop the captured scanner before publishing the recoverable error state.
- If stop succeeds, a fresh explicit user action can start a new scan session.
- If stop fails, show a recovery instruction to close and reopen the scanner;
  do not imply that the camera is safely idle.
- Add a widget regression test that injects a stream error, verifies one stop,
  then verifies a second explicit start reaches the driver.

## Ownership

The host owns the scan session state, user-visible error handling and explicit
recovery action. The adapter remains responsible for serializing native
start/stop/dispose operations and sanitizing platform errors. No new registry,
permission framework or hardware lifecycle service is introduced.

## Validation boundary

Run host formatting, analysis, widget tests, Android debug APK compilation and
iOS simulator compilation in CI. Fake-driver tests validate host recovery
semantics but do not prove runtime camera interruption behavior. Physical
Android/iOS interruption, permission revocation, camera contention and
repeated-session tests remain part of the M2e device release gate.
