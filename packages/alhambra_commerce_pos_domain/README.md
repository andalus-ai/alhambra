# Alhambra Commerce POS Domain

Pure Dart contracts for independently composable POS capabilities.

## Current scope

- `POSOrderPayloadEnvelope`: stable serializable POS order submission snapshot.
- `posOrderPayloadSchemaVersion`: persisted schema identifier.
- `POSOrderSaveErrorMessagePolicy`: host-owned safe error-message policy.
- `FallbackPOSOrderSaveErrorMessagePolicy`: conservative non-disclosing
  default.

The package is independent of legacy POS `Order`, Product, Customer, Payment,
Flutter, routing, Kaysir services, Alhambra plugin runtime and persistence
engines. The legacy application remains responsible for mapping its order
model into the stable payload contract and for providing transport-specific
error classification.

## Compatibility

The payload schema identifier remains `kaysir.pos.order.v1`. Do not change
its JSON shape or idempotency-key derivation without a versioned migration
that can read queued offline orders.

The fallback error policy never returns raw exception text. Hosts that need
transport-aware messages must inject an implementation at the application
composition boundary.

## Validation

Run `dart analyze` and `dart test` from this package directory.
