# POS mobile camera interruption and permission recovery M2k

## Decision

Do not infer that a camera session is healthy merely because the host's
`_scanning` flag is true. The host currently handles errors emitted by the
adapter's barcode-reading stream and handles errors returned by an explicit
`start()`. That does not, by itself, prove that every native camera interruption
is surfaced through that stream.

The pinned `mobile_scanner` 7.5.1 controller exposes observable state
(`isRunning`, `isStarting`, `hasCameraPermission`, and `error`) through its
`ChangeNotifier`/value model. The adapter currently delegates barcode events
and start/stop/dispose, but does not expose controller-state changes through the
existing POS scanner port. Do not add a second host lifecycle manager or assume
that a permission change made in system settings is always pushed to a
backgrounded app.

## Current behavior and boundaries

- Camera permission is requested only after the explicit Start action.
- A permission denial returned by `start()` is mapped to sanitized host guidance.
- Returning from Settings or resuming the app never auto-starts scanning.
- The host stops capture for app lifecycle transitions and requires an explicit
  Start action to resume.
- An error emitted by the scan stream invalidates the current scan session,
  stops the captured scanner instance, and offers explicit recovery.
- A successful simulator build or fake-driver test does not prove camera
  contention, OS-level interruption, or permission revocation behavior.
- Passive permission revocation while the app is not active is not promised.
  The next explicit Start is the revalidation point unless a platform device
  test proves a stronger notification contract.

## Required physical-device cases

Run on physical Android and iPhone devices, using non-customer test labels:

| ID | Scenario | Expected result |
|---|---|---|
| INT-01 | Another app takes the camera while POS is scanning | POS leaves the active state, releases its session where possible, and displays sanitized recovery guidance. |
| INT-02 | OS interrupts camera use (incoming call, lock/unlock, camera privacy control) | No stale active UI; no crash; recovery requires an explicit Start. |
| PERM-05 | Revoke camera permission in system settings while POS is backgrounded | On return, no automatic capture; explicit Start re-checks permission and shows actionable denial guidance if access is unavailable. |
| PERM-06 | Restore permission after PERM-05 | Returning to POS does not auto-start; a fresh Start succeeds. |
| ERR-04 | Camera becomes unavailable during an active scan | The host does not continue presenting a false healthy scan session. |
| REC-01 | Recover after INT-01 / INT-02 / ERR-04 | A fresh explicit Start succeeds without recreating the POS composition, or the host clearly instructs the operator to reopen it if native teardown failed. |

Record OS/device version, app build SHA, exact steps, sanitized outcome, and
whether the camera indicator/session was released. Never include barcode
payloads, camera frames, personal data, or raw native exception messages.

## Implementation gate

Before adding controller-state observation to the adapter:

1. Verify the exact 7.5.1 state transitions on Android and iOS devices.
2. Establish whether `MobileScannerState.error` is emitted for each interruption
   and whether it remains set after a successful explicit restart.
3. Prevent duplicate reporting when the same failure is both returned by
   `start()` and published through controller state.
4. Distinguish expected host-initiated stop/background transitions from
   unexpected camera loss.
5. Preserve the existing `POSBarcodeScannerPort`; keep plugin-specific state
   inside the optional mobile adapter and map only sanitized failures outward.
6. Add deterministic fake-driver tests for any new adapter event contract, then
   repeat the physical-device matrix.

Do not add a second permission service, scanner registry, lifecycle coordinator,
or camera-session framework. If 7.5.1 does not provide a reliable signal for a
case, document that limitation and retain explicit Start as the recovery check.

## Release status

This milestone adds test coverage requirements and records an implementation
boundary. It does not mark any physical-device case as passed. The M2e release
gate remains HOLD until signed Android and iOS device records exist.
