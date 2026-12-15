# Commerce POS outbox persistence lifecycle M22

## Decision

M22 hardens the POS host-side outbox notifier's asynchronous persistence
lifecycle. It does not introduce a concrete database adapter, claim encryption
or crash durability, rotate keys, or change the v1 persisted schema.

The host still owns durable storage and encryption. Missing production
composition remains fail-closed.

## Changes

- Serialize snapshot writes so a later mutation cannot overtake an earlier
  write and leave an older snapshot as the final persisted value.
- Keep the queue moving after an earlier write fails, allowing a later complete
  snapshot to repair the persisted state.
- Attach an error observer to fire-and-forget mutations to avoid unhandled
  asynchronous errors while preserving explicit error propagation through
  `flushPersistence()`.
- Expose the latest write failure through `persistenceError`; a successful
  latest write clears it.
- Preserve local mutations made while asynchronous hydration is in progress;
  hydration does not overwrite the in-memory state with a stale read.

## Tests added

The host Flutter test suite now covers:

- failed write propagation and successful subsequent recovery;
- serialized writes and newest-snapshot-wins behavior;
- local mutation during hydration without stale-state overwrite.

These tests exercise the notifier with a deterministic in-memory test port.
They do not prove real database atomicity, process-restart durability,
cross-isolate locking, encryption, platform secure storage or backup recovery.

## Compatibility and safety

- No change to `kaysir.pos.order_outbox.v1` or `kaysir.pos.order.v1`.
- No change to idempotency keys, entry transitions, retry semantics or network
  delivery behavior.
- No production in-memory fallback.
- No new storage or cryptography dependency.
- The host must still await `flushPersistence()` at lifecycle/critical
  boundaries and handle its failure before claiming that a local mutation is
  durably saved.

## Validation

Source changes and tests were added to the M22 branch. Dart format, analyzer,
and Flutter tests were not executed in this environment. CI/device evidence
must be reviewed before merge; no passing test or production durability claim
is made here.
