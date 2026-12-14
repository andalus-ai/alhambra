# POS Mobile Adapter Teardown Race (M2h)

## Problem

The scanner adapter serializes start, stop and dispose. Its teardown contract
needs explicit regression coverage for two distinct races:

- Disposal requested while a native camera start is already in flight.
- Disposal requested after a start has been queued but before that start enters
  the serialized operation queue.

Without a precise contract, a queued start could begin after its owner has
released the scanner, or disposal could release the native controller before
an in-flight start has settled.

## Contract

- `dispose()` sets the disposal-requested fence synchronously.
- A queued start that has not entered its serialized action observes that
  fence and fails without touching the native driver.
- A start already executing is allowed to settle; disposal remains queued
  behind it.
- If that start succeeds, teardown stops the running driver before disposing
  it.
- The existing serialized queue remains usable after operation failures.
- Repeated disposal returns the same disposal future.

## Regression coverage

The adapter tests cover both orderings with a controllable fake driver:

1. Gate a native start, request disposal, verify stop/dispose have not run,
   release startup, then verify exactly one stop precedes exactly one dispose.
2. Queue start and immediately request disposal, verify the driver start is
   never called and the driver is disposed exactly once.

## Ownership

The adapter owns serialized native driver lifecycle and deterministic resource
release. The host owns when to request scanning, foreground/background policy,
permission rationale and replacement of compositions. Product/Order owns
business-level barcode interpretation and order idempotency.

## Validation boundary

These are fake-driver unit tests. They do not replace physical Android/iOS
camera permission, interruption, backgrounding or device resource tests in
the M2e release gate.
