# F&B module rules

These rules apply to `modules/fnb/**` and supplement repository
`AGENTS.md` and `modules/AGENTS.md`. They may add F&B-specific constraints
but must not weaken the general plugin, security, compatibility or migration
rules.

## Classification and ownership

- Treat F&B as a vertical/product family composed from reusable capabilities.
- Keep Restaurant, Kitchen and other F&B workflows independently selectable
  where their actual package/API boundaries support it.
- `ky_fnb_core` owns shared F&B vocabulary only. Do not turn it into a dumping
  ground for restaurant-only, kitchen-only, persistence or application state.
- Restaurant owns floor/service/seating and restaurant operations.
- Kitchen owns preparation tickets, stations, firing, pacing and handoffs.
- Menu and Recipe/Production ownership must be explicit; use one canonical
  shared contract rather than aliases that conceal duplicate implementations.
- Reservation remains part of Restaurant until independent adoption and
  lifecycle evidence justifies a separate capability.
- Catering, Coffee and Bakery are optional vertical extensions, not mandatory
  dependencies of the shared core.

## External capability boundaries

- Reuse Commerce Product/Catalog, Cart, Checkout, Order and POS. Do not add a
  second product catalog, cart, checkout, sales order or cashier engine.
- Payment outcomes belong to Payment; stock ledger and stock movements belong
  to Inventory; accounting and financial truth belong to Finance.
- Customer and identity master records belong to their respective capabilities.
- F&B may define operational references, recipe demand, preparation commands
  and read models, but cross-capability writes must use explicit host-injected
  ports/contracts.
- Host owns persistence, trusted tenant/workspace/principal scope,
  authorization, routing, plugin activation and concrete service adapters.
- UI visibility, route presence and client role flags are never authorization.

## Domain and workflow invariants

- Distinguish a Commerce order from a kitchen preparation ticket and from a
  production batch. Give each lifecycle one owner and explicit correlation IDs.
- A kitchen ticket is created from an accepted order/production request; it
  must not create or settle a sale.
- Model ticket state transitions explicitly; reject illegal transitions and
  stale revisions rather than silently overwriting them.
- Preserve idempotency for duplicate order-to-kitchen dispatch, retries,
  offline replay and handoff confirmation.
- Keep allergy, dietary and food-safety context attached to the relevant
  service/order/ticket boundary. Do not silently drop it when adapting DTOs.
- Recipe ingredient demand is not an inventory movement. Stock reservation,
  consumption, waste and adjustment require explicit Inventory outcomes.
- Recipe costing and menu margin are projections/inputs, not an alternative
  Finance ledger.
- Use immutable DTOs at package boundaries and bounded histories/queues for
  operational UI state.

## UI and host integration

- Prefer small screens, widgets, controllers and typed read/command ports over
  monolithic screens or global providers.
- Screens must support host-supplied live data, loading, empty, stale, error,
  retry and unsupported states. Demo snapshots are previews/test fixtures only.
- Keep route definitions adaptable by the host; do not bind the capability to
  one application's router, shell or service locator.
- Kitchen display, restaurant workspace, cashier/POS and customer ordering are
  separate contributions that hosts may compose in different layouts.
- Reuse the Home/Admin shells and layout contracts; dashboards are optional
  feature contributions, not the application shell.

## Consolidation safety

Before moving, deleting or merging code, trace:
1. imports, exports, `part` directives and package manifests;
2. routes, deep links, providers, dependency injection and plugin registrations;
3. persisted keys, JSON field names, generated serializers and migration paths;
4. tests, examples, app consumers and public API users;
5. equivalent behavior, not merely matching filenames or class names.

Keep compatibility exports/adapters until consumers and persisted formats have
been migrated and verified. Do not bulk-delete `legacy/`, large old screens,
providers or similarly named model classes without evidence. Document the
disposition as Keep, Canonicalize, Migrate, Forward, Freeze or Retire.

## Validation

For each changed package:
- Run `dart format` on changed Dart files.
- Run `flutter analyze` and `flutter test` from that package/workspace.
- Test shared core compatibility from both Restaurant and Kitchen.
- Test order-to-kitchen dispatch idempotency, tenant/scope isolation, stale
  revision rejection and legal transition behavior when those paths change.
- Test host composition without the legacy app or global provider wiring.
- Report exact commands and results. Never claim a check that was not run.
