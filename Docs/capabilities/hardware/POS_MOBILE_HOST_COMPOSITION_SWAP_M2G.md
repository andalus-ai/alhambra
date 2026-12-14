# POS Mobile Host Composition Replacement Race (M2g)

## Problem

The host view accepts an injected `POSMobileHardwareComposition`. A parent can
replace that composition while the old scanner's native `start()` is pending.
Without an ownership fence, the old asynchronous continuation can update the
new view's state or resolve `_scanner` again and accidentally stop the new
composition.

The same ownership issue applies to late scan events, stream errors and stop
completion callbacks from the old composition.

## Implementation

- Increment a host-local composition generation whenever the injected
  composition changes and when the host is disposed.
- Capture the scanner instance and generation before every asynchronous
  lifecycle operation.
- After each await, ignore UI mutations if the captured generation is stale.
- A pending start that belongs to a replaced composition is stopped through
  its captured old scanner, never through the replacement scanner.
- Ignore stale scan events and stream errors after the subscription is
  replaced.
- Dispose the old composition and cancel its scan subscription on replacement.
- Keep the existing lifecycle generation fence independent: composition
  ownership and app foreground lifecycle are separate invalidation domains.

## Invariants

1. An old composition cannot mutate the replacement view's scanning status.
2. An old start/stop continuation cannot operate on the new scanner.
3. Replacement and disposal invalidate pending callbacks.
4. The replacement scanner remains idle until a new explicit user action.
5. Camera permission remains user-initiated; resume never auto-starts capture.

## Regression coverage

The host widget test gates the old scanner's start future, swaps in a new
composition, then completes the old start. It verifies the old scanner is
stopped and disposed, the replacement scanner is not started or stopped, and
the host remains idle.

## Validation boundary

This is deterministic fake-driver widget coverage. It does not prove physical
camera behavior, OS permission UX, or Android/iOS device compatibility. Those
remain governed by the M2e physical-device release gate.
