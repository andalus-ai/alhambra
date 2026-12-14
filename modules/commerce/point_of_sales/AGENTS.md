# POS module contribution rules

These rules apply to `modules/commerce/point_of_sales/**` and refine the
repository-level `AGENTS.md`.

## Capability ownership

- Keep POS domain contracts independent from Flutter widgets, routing, global
  application providers, Kaysir services and concrete persistence engines.
- POS may depend on shared Commerce capability contracts, but must not copy
  Product, Customer, Money, Payment, Inventory or Fulfillment domain models.
- The cashier UI and plugin adapter are composition layers; they must consume
  POS application/domain contracts rather than reimplementing order behavior.
- The Alhambra plugin adapter may depend on `alhambra_plugin_api`; POS domain
  and application packages must not depend on plugin runtime or workbench UI.

## Extraction discipline

- Extract one vertical slice at a time into an explicit package with a
  `pubspec.yaml`, public library entrypoint, dependency declarations and
  package-level tests.
- Do not move source verbatim if it still imports Kaysir application services,
  global providers, router APIs or feature widgets.
- Keep temporary forwarding exports when migrating old imports; maintain one
  implementation and remove forwarding only after consumers migrate.
- Preserve serialized payload schemas, idempotency derivation and offline
  outbox behavior unless a versioned migration is explicitly reviewed.
- Do not replace an unknown persistence implementation with an in-memory
  fallback in production.

- For POS outbox state, activity and codec types, depend on
  `package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart` in
  production code. The legacy `order_save_outbox*.dart` forwarding exports are
  compatibility-only; retain a focused host test that imports them until a
  separately reviewed downstream deprecation/removal milestone.

## Required extraction checks

- Inspect all direct imports and transitive imports before choosing a package
  boundary.
- Verify the package can resolve dependencies without the root Alhambra app.
- Add tests for public API, serialization compatibility, failure handling and
  lifecycle/restart behavior where applicable.
- Update the capability documentation and package compatibility inventory.
