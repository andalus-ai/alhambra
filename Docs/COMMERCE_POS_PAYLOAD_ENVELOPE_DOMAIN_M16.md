# Commerce POS payload envelope domain M16

## Outcome

M16 extracts the serializable `POSOrderPayloadEnvelope` value object and its
persisted schema identifier into the pure Dart package
`alhambra_commerce_pos_domain`.

The legacy POS module retains the Order-to-payload mapper and its previous
source path. That adapter imports and re-exports the package type, so existing
outbox and UI imports continue to resolve while the domain contract becomes
independently reusable.

## Ownership

- The domain package owns the envelope fields, JSON encoding/decoding and
  schema identifier.
- The legacy POS application owns mapping from its Order/Product/Customer/
  Payment/Fulfillment models into the payload map.
- The host owns persistence, encryption, API submission and authorization.
- The Alhambra plugin runtime is not a dependency of the POS domain.

## Compatibility guarantees

- Keep `kaysir.pos.order.v1` unchanged.
- Preserve JSON keys: `schemaVersion`, `idempotencyKey`, `source`,
  `preparedAt` and `payload`.
- Preserve the existing idempotency-key derivation:
  `pos-order:{order.id}:{order.status}:{order.createdAt UTC ISO timestamp}`.
- Keep the legacy `order_payload_envelope.dart` import path as an adapter.
- No outbox schema, LocalDB data, encryption key or persistence behavior is
  changed by this extraction.

## Package constraints

`alhambra_commerce_pos_domain` is pure Dart and has no runtime dependencies.
It must not import Flutter, Riverpod, GoRouter, Kaysir services, Product or
other host-owned application models, persistence engines or Alhambra plugin
runtime.

## Validation

The package includes focused tests for:
- round-trip compatibility with the existing payload schema;
- required-field validation;
- rejection of non-string map keys;
- immutable decoded nested payload maps/lists.

Run `dart format`, `dart analyze` and `dart test` from the package. The
Alhambra host must also resolve the new path dependency and run its Flutter
analysis/tests before the legacy application adapter is considered migrated.

## Deferred

M16 extracts only the envelope contract. The Order mapper remains application
coupled by design. The Kaysir-specific error-copy dependency and outbox state/
codec extraction are separate follow-up work; do not move those files into
this package verbatim.
