# POS Offline Outbox Corruption Safety — M11

## Outcome

M11 removes the destructive fallback that converted every outbox decode failure
into an empty queue.

The repository now:

- Returns an empty outbox only when no snapshot exists.
- Throws `POSOrderSaveOutboxCorruptionException` when a stored snapshot has an
  unsupported schema or fails codec validation.
- Includes an immutable copy of the unreadable snapshot and the original
  `FormatException` in the exception so host recovery tooling can inspect it.
- Leaves the persisted snapshot untouched on decode failure.
- Rejects a non-null stored value that is not a map instead of treating it as
  an absent snapshot.

This makes hydration failure observable. It prevents a corrupt/incompatible
snapshot from silently appearing as an empty queue and subsequently being
overwritten by ordinary outbox mutations.

## Recovery contract

The repository intentionally does not guess how to quarantine or rewrite a
snapshot. The current LocalDB integration exposes preference read/write at
this seam; its delete/rename/atomic-move and encryption migration semantics
have not been verified.

A host recovery workflow should:

1. Stop automatic outbox synchronization and writes for the affected store.
2. Preserve the original encrypted storage and record the corruption error.
3. Export or quarantine the raw snapshot through a storage API with verified
   atomicity and access controls.
4. Attempt a version-specific migration only when the source schema is known.
5. Require an explicit operator/recovery decision before replacing the
   canonical snapshot.
6. Resume synchronization only after successful decode and integrity checks.

Do not catch this exception and substitute an empty queue in UI/provider code.
Surface a recoverable storage-health state and keep the cashier from claiming
that queued orders have been safely restored.

## Encryption/key-management gate

The default LocalDB encryption password
`kaysir-pos-outbox-local` remains a production blocker. M11 does not rotate
or remove it because LocalDB's key derivation, initialization lifetime,
secure-storage integration, encrypted-data migration and rotation behavior
have not been verified from the dependency contract.

A follow-up must inspect the actual LocalDB package implementation and
introduce host-injected key material with a backward-compatible migration.
Do not use a source literal, compile-time environment constant, tenant ID,
device ID or user-entered UI value as the production encryption key.

## Verification

- Repository load behavior reviewed: decode errors are no longer converted to
  an empty outbox.
- Non-map persisted values now fail explicitly.
- The raw snapshot remains unchanged by the load path.
- Dart format, analyzer and automated tests were not run in this GitHub editing
  session. CI validation is required before merge.
- Dedicated automated regression tests should cover absent snapshot, valid
  snapshot, unsupported schema, malformed entry, count mismatch, non-map
  storage value, and proof that the original snapshot is not overwritten on
  failed hydration.
