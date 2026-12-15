# Commerce POS outbox persistence lifecycle M22

## Decision

M22 hardens the POS outbox notifier's asynchronous persistence lifecycle. It
does not introduce a concrete database adapter, claim encryption or crash
durability, rotate keys, or change the v1 persisted schema.

The host still owns durable storage and encryption. Missing production
composition remains fail-closed.

## Changes

- Serialize snapshot writes so a later mutation cannot overtake an earlier
  write and leave an older snapshot as the final persisted value.
- Keep the write queue moving after an earlier write fails, allowing a later
  complete snapshot to repair persisted state.
- Attach an error observer to fire-and-forget mutations while preserving
  explicit error propagation through `flushPersistence()`.
- Expose the latest write failure through `persistenceError`; a successful
  latest write clears it.
- Preserve local mutations made while asynchronous hydration is in progress;
  hydration does not overwrite the in-memory state with a stale read.

## Tests added

The host Flutter test suite covers failed-write propagation and recovery,
serialized writes/newest-snapshot-wins behavior, and local mutation during
hydration without stale-state overwrite.

These tests exercise the notifier with a deterministic in-memory test port.
They do not prove real database atomicity, process-restart durability,
cross-isolate locking, encryption, platform secure storage or backup recovery.

## Compatibility and safety

- No change to `kaysir.pos.order_outbox.v1` or `kaysir.pos.order.v1`.
- No change to idempotency keys, entry transitions, retry semantics or network
  delivery behavior.
- No production in-memory fallback or new storage/cryptography dependency.
- The host must await `flushPersistence()` at lifecycle/critical boundaries
  and handle failure before claiming a local mutation is durably saved.

## Validation

Tests were added but Dart format, analyzer and Flutter tests were not executed
in this environment. CI/device evidence must be reviewed before merge; no
passing test or production durability claim is made here.
