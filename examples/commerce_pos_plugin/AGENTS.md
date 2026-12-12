# Commerce POS Plugin Instructions

- Keep this package independent of legacy `ky_core`, Riverpod, GoRouter,
  POS domain models, database entities and backend clients.
- POS is a terminal experience/composition layer, not a second Cart, Checkout,
  Order, Payment, Product or Inventory implementation.
- Inject host-owned ports. Never accept tenant IDs, principal IDs, credentials
  or permission flags from UI input.
- The host derives trusted scope from authentication and authorizes every
  terminal/register/sale operation.
- Keep terminal projections immutable and presentation-oriented.
- Sale launch must delegate to host-composed shared capabilities.
- Hardware/device integrations are optional separate adapters.
- Do not remove or rewrite legacy cashier routes/providers until consumer,
  route, persistence and behavior compatibility audits pass.
- Add lifecycle cleanup and adapter tests for future contributions.
- These are trusted compiled Dart plugins, not downloaded-code sandboxes.
