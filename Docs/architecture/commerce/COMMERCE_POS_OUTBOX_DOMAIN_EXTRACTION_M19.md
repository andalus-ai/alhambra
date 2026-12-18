# Commerce POS outbox domain extraction M19

## Outcome

M19 moves the POS offline-order domain state, entry/activity value objects and
v1 snapshot codec into the pure-Dart package
`alhambra_commerce_pos_domain`.

The package now owns:

- `POSOrderSaveOutboxStatus`, `POSOrderSaveOutboxEntry` and immutable
  `POSOrderSaveOutbox` state transitions;
- `POSOrderSaveOutboxActivity` and its stable activity type names;
- `POSOrderSaveOutboxCodec` and the
  `kaysir.pos.order_outbox.v1` schema identifier;
- existing payload envelope and safe error-policy contracts.

## Compatibility

- The v1 schema identifier and JSON field names are unchanged.
- Interrupted `sending` entries recover to `pending` by default.
- Explicit `resetInFlight: false` retains the original status for inspection
  and deterministic fixture round trips.
- Entry idempotency keys, activity names, timestamp representation and bounded
  activity history remain unchanged.
- Default error handling persists the safe fallback, not raw exception text.
- The M18 golden fixture is shared by package-level Dart tests and the host
  Flutter compatibility test.
- Existing legacy paths for state, activity and codec remain forwarding exports
  so current imports continue to compile during migration.

## Ownership boundary

The domain package does not own persistence, encryption, encryption-key
resolution, LocalDB, retry scheduling, transport submission, Riverpod providers,
Flutter widgets or Kaysir error classification. The Alhambra host continues to
compose the existing Kaysir error policy and host-injected snapshot store.

The legacy `order_save_outbox_error_copy.dart` remains an application adapter.
The host repository/provider and sync orchestration remain in the module.

## Validation coverage added

- Package-level fixture decode and deterministic v1 round-trip.
- Default interrupted-send recovery.
- Rejection of inconsistent counts, unknown statuses and non-string payload
  map keys.
- Idempotent enqueue, sending/sent/removal transitions, failure sanitization,
  explicit retry and activity retention limit.
- Existing host Flutter test continues to validate the legacy imports and
  storage composition boundary.

## Deferred

- Do not remove forwarding exports until import/reference and downstream
  consumer audits prove migration is complete and a deprecation window is met.
- Encryption-key rotation and the unresolved legacy LocalDB re-key contract are
  not part of this change.
- Durable storage, cross-process coordination and delivery guarantees remain
  properties of the configured host adapter, not this domain package.

## Validation status

The source and tests are added, but Dart/Flutter formatting, analysis and test
execution must be observed in CI before this extraction is considered
validated. No local toolchain pass is claimed.
