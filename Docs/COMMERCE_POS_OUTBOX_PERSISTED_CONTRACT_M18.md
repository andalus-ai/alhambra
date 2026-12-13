# Commerce POS outbox persisted contract M18

## Purpose

Capture the current POS outbox persistence format before extracting its state,
activity and codec implementation into the pure-Dart
`alhambra_commerce_pos_domain` package.

## Golden fixture

`alhambra/test/fixtures/commerce/pos_order_save_outbox_v1.json` records the
legacy `kaysir.pos.order_outbox.v1` shape, including envelope fields, entry
metadata, timestamps, status names, nullable fields, activity names and counts.

The host compatibility tests decode the fixture with the existing codec and
assert the recovery behavior. With the default `resetInFlight: true`, persisted
`sending` entries return to `pending`; disabling recovery preserves the
original status and allows a deterministic encode/decode round-trip.

## Invariants captured

- Schema identifier remains `kaysir.pos.order_outbox.v1`.
- Entry JSON retains `idempotencyKey`, `status`, `attempts`, timestamps,
  `lastError` and nested `envelope`.
- Envelope schema remains `kaysir.pos.order.v1`.
- Activity JSON retains `type`, `occurredAt`, `idempotencyKey`, `orderId`,
  `message` and `count`.
- Unknown or inconsistent persisted data fails with `FormatException`.
- Duplicate enqueue remains idempotent.
- Activity retention remains bounded by the current limit of 50.
- The repository must preserve corrupt snapshots; it must not replace them with
  an empty outbox.

## Scope boundary

M18 captures compatibility evidence only. It does not change the persisted
schema, encryption, key resolution, host snapshot-store port, retry behavior
or production persistence adapter. The legacy outbox source remains in place
until the next extraction milestone consumes this fixture.

## Validation

Run the focused Flutter test from the `alhambra` host workspace:

```sh
flutter test test/commerce/pos_order_save_outbox_persisted_contract_test.dart
```

Then run the full host test/analyzer checks and the pure-Dart package checks
when the package extraction is performed.


## Follow-up

M19 consumes this fixture and extracts the state, activity and codec into
`packages/alhambra_commerce_pos_domain`. The original schema and recovery
invariants remain unchanged; see the package README and M19 milestone record.
