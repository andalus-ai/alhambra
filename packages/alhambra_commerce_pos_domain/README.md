# Alhambra Commerce POS Domain

Pure Dart contracts for independently composable POS capabilities.

## Current scope

- `POSOrderPayloadEnvelope`: stable serializable POS order submission snapshot.
- `posOrderPayloadSchemaVersion`: persisted schema identifier.

The envelope is independent of legacy POS `Order`, Product, Customer, Payment,
Flutter, routing, Kaysir services, Alhambra plugin runtime and persistence
engines. The legacy application remains responsible for mapping its order
model into this stable payload contract.

## Compatibility

The current schema identifier remains `kaysir.pos.order.v1`. The package
extracts the existing value object without changing field names, JSON shape or
idempotency-key derivation. Do not change the schema without a versioned
migration that can read queued offline orders.

## Validation

Run `dart analyze` and `dart test` from this package directory.
