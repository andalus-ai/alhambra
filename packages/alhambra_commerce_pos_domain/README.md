# Alhambra Commerce POS Domain

Pure Dart contracts for independently composable POS capabilities.

## Current scope

- `POSOrderPayloadEnvelope`: stable serializable POS order submission snapshot.
- `POSOrderSaveErrorMessagePolicy`: host-owned safe error-message policy.
- `FallbackPOSOrderSaveErrorMessagePolicy`: conservative non-disclosing
  default.
- `POSOrderSaveOutbox`, entry/status and activity contracts.
- `POSOrderSaveOutboxCodec` and the `kaysir.pos.order_outbox.v1` snapshot schema.

The package has no runtime dependency on Flutter, Riverpod, Kaysir, transport
clients, persistence engines or the Alhambra plugin runtime. The legacy POS
application owns Order mapping, Kaysir-specific error classification, host
snapshot storage, encryption/key resolution, scheduling and network submission.

## Persisted compatibility

The payload schema remains `kaysir.pos.order.v1`; the outbox snapshot schema
remains `kaysir.pos.order_outbox.v1`. Keep field names, enum names, idempotency
keys, status recovery and activity retention compatible. A versioned migration
is required before changing persisted shapes or key derivation.

The default decoder resets interrupted `sending` entries to `pending`, matching
the legacy recovery behavior. Hosts may explicitly disable this for inspection
or deterministic round-trip tests. The default error policy never persists raw
exception text; the application injects transport-aware classification.

## Compatibility imports

Legacy source paths under
`modules/commerce/point_of_sales/order/utils/` remain forwarding exports for
outbox state, activity and codec types. New code should depend directly on this
package. Remove those facades only after all in-repository and downstream
consumers have migrated and the deprecation window is agreed.

The outbox state, activity model and codec are pure-Dart domain contracts.
The host owns snapshot persistence, encryption/key resolution, scheduling and
network submission. Legacy POS import paths remain forwarding exports during
consumer migration; do not remove them before the repository and downstream
consumer audit is complete.

## Validation

From this package directory run:

```sh
dart format --output=none --set-exit-if-changed .
dart analyze
dart test
```

The Flutter host also retains a persisted-fixture compatibility test and a
storage-composition test. The domain package does not claim to provide durable
storage, encryption, cross-process coordination or exactly-once delivery.
