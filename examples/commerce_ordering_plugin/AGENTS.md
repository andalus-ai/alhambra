# Commerce Ordering Plugin Instructions

- Keep this package independent of legacy `ky_core`, Riverpod, GoRouter,
  POS models, Product persistence and backend clients.
- Inject host-owned Cart, Checkout, Payment, Fulfillment and Order ports.
- Never accept tenant IDs, principal IDs, credentials or permission flags from
  plugin UI input. Adapters derive trusted scope from host authentication.
- Payment authorization must remain an explicit user action. Never authorize
  during view construction, plugin activation or checkout draft loading.
- Order submission must validate checkout ownership, payment authorization,
  fulfillment quote, quote expiry and idempotency in the owning backend.
- Pricing owns monetary calculation; expose formatted labels only. Do not add
  a second Money, Product, Customer, Payment or Inventory domain type.
- Keep UI state local and disposable; persistence and transaction state belong
  to owning services.
- Add tests for adapter validation, duplicate IDs, failed operations, checkout
  state changes and lifecycle cleanup when changing behavior.
- These examples are trusted compiled Dart plugins, not downloaded code sandboxes.
