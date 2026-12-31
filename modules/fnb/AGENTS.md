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

## Reuse-first F&B implementation

Before implementing any restaurant, kitchen, menu, recipe, reservation,
catering, coffee, bakery or F&B reporting feature:

1. Search the whole repository, not only `modules/fnb/`, for existing
   capability owners and reusable APIs.
2. Inspect Commerce Product/Catalog, Cart, Checkout, Order, POS, Payment and
   Inventory; Finance; Customer/Identity; Workforce; Logistics; Hardware;
   Home/Admin/Workspace shells; Alhambra UI and plugin API/runtime/host.
3. Reuse the existing public package API, model, controller, service, widget,
   adapter, shell or plugin contract wherever it already satisfies the need.
4. If the existing implementation is incomplete, extend its canonical owner
   or introduce a narrow adapter/contribution. Do not copy its code into F&B.
5. Record any new F&B-owned type or package with its domain owner, reason an
   existing capability cannot own it, dependency direction and migration plan.

Specific reuse expectations:
- Reuse Commerce Product/Catalog for sellable identity, categories and catalog
  metadata; F&B menu models may add meal-service presentation, availability,
  variants/modifiers and dietary context without cloning product master data.
- Reuse Commerce Order/Checkout/Cart/POS/Payment for sale lifecycle, cashier
  and payment. Kitchen consumes accepted order lines through an explicit
  adapter and owns only preparation tickets.
- Reuse Inventory for ingredient stock, reservations, consumption, waste and
  movements. Recipes express ingredient requirements; they do not implement
  another stock ledger.
- Reuse Finance for accounting, tax/financial records and authoritative
  costing outcomes. F&B may provide operational costing inputs/projections.
- Reuse Customer/Identity for people and organizations; F&B keeps scoped
  service/reservation references and workflow context.
- Reuse Workforce for staff identity/assignment where suitable; F&B may own
  station-specific work allocation rules only when they are genuinely distinct.
- Reuse Logistics/delivery capabilities for fulfillment and dispatch; do not
  create another generic fleet/driver/tracking system.
- Reuse Hardware adapters for printers, scanners, cash drawers and terminals;
  device integrations remain optional and host-authorized.
- Reuse Home/Admin/Workspace shells, layout contracts and Alhambra UI
  primitives. Restaurant/Kitchen dashboards are optional feature contributions,
  not new application shells.

Never import another package's private implementation or create mutual
package dependencies to achieve reuse. Use public APIs and host-injected ports;
keep the dependency graph acyclic.

## Supply Chain Inventory handoff

- The legacy `modules/commerce/inventory/` tree is transitional; do not add new canonical stock, lot, receipt, reservation, quarantine, recall or movement ownership there.
- Keep F&B lot snapshots and FEFO planning advisory. The optional `FnbProductionLotTraceabilityPort` remains a host seam until a Supply Chain-owned Inventory API exists.
- Do not create a second F&B lot/stock repository. The future Supply Chain owner must provide atomic, tenant-scoped reservation and lifecycle commands; the host supplies trusted scope and authorization.
- Follow [F&B Supply Chain Inventory Handoff M16](../../Docs/FNB_SUPPLY_CHAIN_INVENTORY_HANDOFF_M16.md) before expanding lot traceability or food-safety workflows.

## Supply Chain Inventory domain package

- New canonical read contracts live in `packages/alhambra_supply_chain_inventory_domain`; depend on its public barrel only.
- `InventoryLotSnapshot` is an Inventory-owned read model, not an F&B lot entity. `InventoryLotReadPort` must be backed by a host adapter that resolves trusted scope and enforces authorization.
- Use `InventoryQuantity`'s integer coefficient/scale representation for exact stock quantities. Do not use `double` as authoritative stock arithmetic or infer unit conversions.
- Keep M15 F&B lot DTOs and FEFO planning as a compatibility seam until an explicit M19 adapter migration; do not duplicate the canonical lot master or ledger.
- M17 does not implement persistence, lifecycle commands, reservations, stock movements or outbox. Those belong to the owning Inventory service/adapter in later milestones.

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
- Use `KitchenOrderDispatchBatch` as the host-adapted Commerce-to-Kitchen
  mapping boundary. Preserve source order revision, line identity, product and
  menu references, quantity, modifiers, dietary/allergen tags and notes.
  Concrete ports must atomically deduplicate by idempotency key and reject
  same-key/different-payload replays; tenant/workspace scope comes from trusted
  host context, never from the DTO or plugin UI.
- `KitchenOrderDispatchAcceptanceService` may only be invoked after Commerce
  accepts an order revision. The host supplies authenticated scope and a
  canonical fingerprint; the service is not an authorization boundary and
  must delegate to the host transaction that commits tickets and outbox
  atomically.
- Model ticket state transitions explicitly; reject illegal transitions and
  stale revisions rather than silently overwriting them.
- Reconcile Commerce order revisions through KitchenOrderRevisionPlan.
  Automatically replace only queued tickets with a known older revision;
  require operator review for firing/plating/ready, closed and legacy tickets.
  Never infer cancellation from a station or line disappearing in a newer
  order revision. Equal-revision replay still requires canonical payload
  equality at the host persistence boundary.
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

- The optional `ky_kitchen_sqlite` adapter implements only the public
  transaction/outbox ports; keep it separate from `ky_kitchen`. Host owns its
  database path, access controls, encryption, backup/restore and lifecycle.
  Ticket reads must always be scope-filtered; stage mutations remain on the
  host's authorized command path.

## Shared Alhambra design-system boundary

- Before adding or extracting any UI component, inspect `packages/alhambra_ui` and its public barrel for an existing primitive or composite that already satisfies the behavior.
- Use the canonical `AH*` prefix and APIs for domain-neutral shared components, including `AHStatusPill`, `AHStatusBadge`, `AHMetricChip` and `AHInlineNotice`.
- Do not create `Fnb*` wrappers or a capability UI package merely to rename or forward a global primitive. New capability-specific UI must add real domain behavior: state-to-visual mapping, workflow composition, specialized interaction/accessibility behavior or capability-owned presentation rules.
- Keep F&B meaning and state mapping in F&B owners; keep neutral visual behavior and tokens in `alhambra_ui`.
- Preserve historical `Fnb*` widgets only as deprecated compatibility adapters until consumers migrate. Do not add new consumers.
- Create a dedicated F&B UI package only when consumer tracing, independent tests/release lifecycle and a genuine specialization justify the boundary.

## Verified Alhambra UI reuse (M5)

- Use `Docs/architecture/fnb/FNB_ALHAMBRA_UI_CONSUMER_AUDIT_M5.md` as the current F&B-to-design-system consumer audit.
- Migrate one-to-one wrappers to direct `AH*` usage at internal call sites where behavior and API parity are verified. Preserve deprecated wrappers and public exports until downstream consumers are traced.
- Do not replace capability-specific components just because their visuals resemble a global atom. Confirm behavior, semantics, accessibility, layout constraints and API parity first.
- Keep Restaurant/Kitchen state-to-visual mapping and domain-facing workflows in their owning capabilities.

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


## Durable ticket actions (M7)

- Ticket stage changes are persisted through `KitchenTicketTransitionPort`,
  implemented by the optional SQLite adapter.
- Each command carries a scoped idempotency ID, expected stage, expected state
  version, authenticated operator context and occurrence time.
- `KitchenTicketActionPlan` remains the canonical legal-transition policy.
  The adapter performs the check and update under one `BEGIN IMMEDIATE`
  transaction; competing stale commands return `staleState`.
- Ticket update and operator audit row commit together. Audit history is
  scope-filtered and records action, previous/next stage, state version,
  operator identity/role/station and UTC occurrence time.
- Schema version 2 adds ticket state versions and the append-only action audit
  table; existing version-1 databases are migrated in place.
- The host remains responsible for authentication, authorization, trusted
  scope, operator identity and board refresh/subscription. This does not wire
  the legacy in-memory controller directly to SQLite.


## Async board integration

- Keep synchronous/in-memory controllers usable without persistence. Introduce
  separate async coordinators when durable query/command ports are composed.
- Inject persistence ports and host-resolved scope; never add concrete database,
  router, state-management or realtime dependencies to domain packages.
- Guard every async board read against out-of-order completion, scope/selection
  changes and disposal. A changed selection must trigger a fresh host lifecycle
  request; stale responses must never overwrite current board state.
- Generate idempotency keys and authenticated operator context at the host
  boundary. Commands must carry the displayed ticket's expected stage and
  monotonic state version; durable adapters remain authoritative.
- Preserve existing workflow guards (including handoff verification) before
  issuing durable commands. UI guards are not authorization and must not replace
  server-side transition validation.
- Reconcile the board from persisted query results after durable command
  outcomes. Do not optimistically treat a command response as the entire
  authoritative board snapshot.


## Restaurant spatial layout builder

These rules apply when changing restaurant floor plans, table/seat selection,
layout editing, spatial assets, 3D previews or camera/AI floor monitoring.

### Ownership and reuse

- Treat the restaurant layout as a consumer of a reusable editor foundation,
  not as a reason to create another generic canvas/editor.
- First locate and inspect the actual `layout_builder`, `ky_layout_builder`,
  and any other layout/canvas/floor-plan packages. Their reported names or
  paths are not proof that a path exists or that the code is reusable.
- Produce a reuse matrix for viewport/transforms, geometry, hit testing,
  selection, manipulation, layers, snapping, history, assets, serialization,
  import/export and responsive interaction before implementation.
- Consolidate generic editor primitives only. Keep POS catalog semantics,
  dashboard widget-grid semantics and restaurant spatial semantics distinct.
- Do not import another package's private `src/` files. Integrate through
  stable public contracts or a host-owned adapter. Keep dependencies acyclic.
- Do not move, rename, delete or deprecate existing builders until imports,
  routes, providers, persisted documents/preferences, generated code, tests
  and downstream consumers have been traced.
- Do not claim that a package is plugin-ready until its actual plugin
  registration, host composition, lifecycle and conformance tests are verified.

### Restaurant spatial domain

- Restaurant owns venue, floor, area, table, seat and spatial-object meaning.
  The generic editor owns only domain-neutral editing mechanics.
- Use stable IDs for venue/floor/area/table/seat and keep visual geometry
  separate from semantic identity and operational state.
- Distinguish reusable asset definitions from placed venue instances.
- Use one documented real-world coordinate unit and explicit world/canvas/
  screen transforms. Persist canonical world geometry, never device pixels.
- Multiple floors and multiple areas per floor are first-class.
- Published revisions are immutable. Layout changes must not silently break
  active/future reservation references; require explicit reconciliation.

### Assets and portability

- Support custom primitive shapes, furniture/composite assets, image assets
  and backgrounds through versioned asset contracts.
- Preserve provenance and licensing metadata for imported assets.
- Validate imported JSON/ZIP/SVG/images, enforce size/type limits and reject
  path traversal or executable/unsafe SVG content.
- Do not export customer, reservation, payment or raw camera data as part of
  a layout package by default.
- Keep reference/background images distinct from validated architectural
  geometry.

### Runtime, reservation and realtime

- A visual availability indicator is not an allocation authority. Use
  host/server-authoritative atomic holds/allocation, expiry and idempotency.
- Keep reservation, occupancy, order preparation, payment and cleaning
  lifecycles separate; build floor overlays as derived projections.
- Realtime consumers must handle duplicate, stale and out-of-order events,
  reconnect and resynchronization. Show stale/unknown states explicitly.
- UI visibility and client-side table status are never authorization.

### Optional 3D and spatial intelligence

- 3D and camera/AI capabilities are optional extensions and must not be
  dependencies of the initial 2D editor.
- Reuse spatial identities and canonical coordinates across 2D, 3D and
  camera mapping; do not create a parallel restaurant domain.
- AI output is an expiring, confidence-bearing observation only. It must not
  directly mutate reservations, orders, payments or inventory.
- Initial vision scope excludes face recognition, biometric identification,
  emotion inference and persistent person tracking.
- Require privacy, retention, access-control, audit and operator-review
  decisions before any camera pilot. Prefer edge inference and do not retain
  raw footage by default.

### Documentation and delivery

- Keep the architecture at
  `Docs/capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_ARCHITECTURE.md` and the
  milestone plan at
  `Docs/migrations/fnb/RESTAURANT_LAYOUT_BUILDER_ROADMAP_M0.md`.
- Update the F&B module README and Docs index when these canonical documents
  change. Do not accumulate this architecture in the root README.
- The first implementation milestone after this documentation baseline is
  the M1 source/consumer audit and ADR, not a speculative rewrite.



## Kitchen realtime synchronization (M10)

- Keep realtime optional and transport-neutral. `ky_kitchen` defines the event and subscription contracts; hosts provide WebSocket, SSE, database change streams, broker or polling adapters.
- Publish only after the durable ticket transaction commits. Events carry a stable event ID and a complete ticket snapshot with monotonic per-ticket `stateVersion`; wall-clock timestamps are not ordering authority.
- Treat delivery as at-least-once, duplicated, delayed, reordered and interruptible. Deduplicate bounded event IDs, reject foreign scope, ignore stale versions and resnapshot durable state on version gaps or reconnect.
- Initial durable snapshot must precede subscription. Reconnect must resnapshot before resuming; use a durable cursor where supported and recover when a cursor expires.
- Host owns authentication, authorization, trusted scope, event publication, transport lifecycle, retry/backoff and durable cursor storage. A client event's scope is a partition selector, never proof of authorization.
- Never make realtime mandatory for a single-device kitchen. Existing async refresh and host-controlled polling remain valid fallbacks; do not add timers or transport packages to the domain package.
- Test duplicate, out-of-order, stale, foreign-scope, revision-gap, reconnect, cancellation and multi-device convergence against each concrete host adapter.


## Operational Kitchen Board integration

- Keep `KitchenBoardScreen` as the reusable presentation surface and use `KitchenBoardOperationalScreen` when durable operations are required; do not silently change preview/demo behavior to require persistence.
- Route operator stage changes through `KitchenBoardAsyncCoordinator` and `KitchenTicketTransitionPort`; never call the in-memory `applyTicketAction` as the production persistence path.
- Refresh scoped ticket reads when station selection changes and use request generations to discard stale asynchronous responses.
- Load persisted audit history through the transition port, filter by trusted scope and ticket, and discard responses for tickets no longer selected.
- Keep trusted scope, authenticated operator identity, authorization, command ID generation and permission checks in the host. Widget callbacks and role labels are not security controls.
- Durable audit history is append-only; do not expose a clear/delete action on persisted audit records. Local in-memory action history is a separate preview convenience.
- Surface loading, refresh, action-in-progress and read-error states without hiding previously loaded ticket data during a refresh.


## Restaurant-to-Kitchen integration (M11)

- Keep the optional `ky_restaurant_kitchen` package as a composition boundary; do not make `ky_restaurant` and `ky_kitchen` depend on each other.
- Restaurant owns tables, reservations, guests and service sessions. Commerce owns accepted orders, order lines and revisions. Kitchen owns preparation tickets, stations, stages and handoff history.
- Integration DTOs may carry opaque IDs and map only vertical-neutral guest context into `ky_fnb_core`. Do not add restaurant-only identifiers to Kitchen's domain models.
- Table, reservation and course references are optional. Walk-in, counter-service, takeaway, bakery and cloud-kitchen flows must not require them.
- Create ticket links only from accepted Commerce order revisions. Preserve source order and line identity, and use idempotent host persistence/outbox handling.
- An order amendment must be reconciled against the source revision and current Kitchen stage. Never silently replace a ticket already in preparation; require explicit review/command policy and preserve audit history.
- Course metadata is context, not a command. Course release/firing is a host policy decision.
- Resolve trusted service-session and order references in the host; DTO identifiers are not authorization. Host owns persistence, authorization, transactions, outbox/saga, routing and lifecycle.
- Test optional references, guest-context mapping, invalid identifiers, duplicate dispatch, amendment conflicts, session closure and outbox recovery at the host boundary.
- Keep this integration independently selectable; do not add it as a mandatory dependency of generic Kitchen or Restaurant UI packages.
## Race-free realtime board synchronization (M11)

- Establish the realtime subscription before taking the durable board snapshot.
  Buffer events until the snapshot is applied, then replay them through the
  same scope, event-ID and per-ticket state-version checks as live events.
- Bound the pre-snapshot event buffer. If it overflows, discard the incomplete
  buffer and recover from a fresh durable snapshot; never silently apply a
  partial event sequence.
- A snapshot completing after a newer event must not roll the board backward:
  retain an already-observed ticket when its stateVersion is greater than the
  snapshot row's version.
- Subscribe at trusted scope and filter station visibility in the coordinator;
  do not make correctness depend on a transport applying a station filter.
- Treat stream completion as a disconnected/reconnecting state. The host owns
  reconnect scheduling and must call reconnect/start; do not add hidden timers.
- Preserve host ownership of authentication, authorization, durable cursors,
  transport lifecycle and retry/backoff. Event payload scope is a partition
  selector, never proof of authorization.


## Restaurant spatial layout integration

- Restaurant spatial meaning (venue/floor/area/table/seat, physical dimensions,
  object placement and operational links) belongs to `ky_restaurant`; generic
  editing mechanics belong to `alhambra_layout_core` and the future shared
  editor UI.
- Reuse `RestaurantLayoutDocumentAdapter` for area-scoped projection to
  `LayoutDocument` / `LayoutNode`. Do not write another conversion layer in
  widgets or duplicate the shared editor document/history implementation.
- Persisted Restaurant spatial geometry is in millimetres. Area bounds are
  floor-local; object placement bounds are area-local. Screen/canvas pixels
  must be converted at the editor viewport boundary.
- Keep editor node IDs separate from canonical table IDs. Table identity is
  carried through `LayoutNode.domainEntityId`; duplicating a table node must
  not silently duplicate or invent a Restaurant table.
- Use open namespaced component kinds (`restaurant.<kind>`) and versioned
  extension properties. Never add Restaurant cases to the legacy POS
  `ComponentType` enum or its renderer.
- Unknown kinds, unsupported versions and unrecognized extension properties
  must be surfaced as unsupported/diagnostic states or rejected explicitly;
  never coerce them to a POS default or silently discard source data.
- The adapter is an in-memory boundary only. The host owns draft persistence,
  tenant scope, authorization, optimistic concurrency, durable revisions and
  publish transactions.
- Do not depend on `ky_layout_builder` as a public extension API until its
  public barrel and extension registration/renderer contracts are implemented
  and tested. Do not copy its duplicated legacy editor source into Restaurant.
- Test projection and reverse conversion per area, table-vs-node identity,
  malformed/unknown kinds, extension versions and preservation of other
  areas. Run `dart format`, `flutter analyze` and `flutter test` in the
  owning package before merge.


## Restaurant shared editor extension (M11)

- Use `RestaurantLayoutComponentRegistry.fromDocument` to contribute Restaurant
  renderers to the shared `alhambra_layout_editor` canvas.
- Use `RestaurantLayoutEditorCanvas` for Restaurant composition. Do not build a
  Restaurant-specific canvas, viewport, gesture engine or local history.
- Persisted Restaurant geometry remains in millimetres. Fit the area into the
  viewport through the shared editor's initial viewport contract; never rewrite
  stored geometry into pixels to make it render.
- Keep table node IDs distinct from `RestaurantTable.id`. Resolve table labels
  and seat presentation through `LayoutNode.domainEntityId` and the Restaurant
  spatial document; unresolved links must remain visibly diagnostic.
- Renderer definitions are immutable, editor-instance scoped, and paint-only.
  They must not mutate domain state, persist changes or perform I/O.
- This milestone renders existing spatial object kinds only. Do not claim a
  palette, property inspector, asset picker, background editor or import/export
  UI until those features have their own contracts and tests.
- The host still owns floor/area selection, draft merging, validation,
  authorization, persistence, revisioning and publish.
## Menu, Recipe and Inventory identity (M12)

- `FnbMenuItem.id` is the stable F&B menu presentation identity;
  `FnbMenuItem.productId` optionally references the canonical Commerce Product.
  Do not replace menu IDs with Product IDs or duplicate Product master data.
- `FnbRecipeIngredient.productId` is the canonical ingredient Product ID.
  Prefer it for warehouse-independent ingredient identity.
- Preserve `inventoryItemId` for compatibility with existing data; treat it as
  a legacy/location-specific InventoryItem reference, not a global product ID.
- Resolve warehouse stock through Inventory using trusted host venue/warehouse
  context. Never infer a stock row from a product name, SKU string or list index.
- Ingredient demand is not a stock reservation or movement. Only explicit,
  idempotent Inventory outcomes may confirm reservation, consumption, waste or
  reversal. Recipe/menu cost remains an operational projection, not Finance truth.
- Preserve product references in historical recipe/order/kitchen snapshots when
  a product is retired. Missing/ambiguous links must remain visibly unresolved.
- See [M12 integration contract](../../Docs/FNB_MENU_RECIPE_INVENTORY_INTEGRATION_M12.md).


## Recipe Production and Inventory Operations (M13)

- Keep recipe scaling and production orchestration in optional
  ky_fnb_production; do not turn ky_fnb_core into a production workflow store
  or add production dependencies to Restaurant/Kitchen.
- A production plan is demand only. It is not a reservation, stock movement,
  consumption record or persisted production batch.
- Scale quantities only against a versioned recipe yield. Preserve ingredient
  units; never silently convert kg/g, L/ml, pieces or package units.
- Require canonical Commerce Product identity for Inventory resolution.
  Preserve legacy inventoryItemId only as a compatibility hint; never use it
  to infer product identity or warehouse authorization.
- Inventory owns reservation, consumption, waste, release, reversal and stock
  movements. Use host-injected ports; do not call callback-driven Inventory UI
  mutation services as if they were transactional commands.
- Reservation, disposition and release commands must be idempotent and
  atomically reject same-key/different-payload replays. Inventory mutations
  and outbox records must commit together in concrete adapters.
- Keep consumed and wasted quantities separate and bounded by the active
  reservation. Kitchen ticket completion is not itself an Inventory command.
- Host resolves trusted tenant/workspace/principal/venue/warehouse scope,
  authorization, batch persistence and operator identity. Command IDs are
  references, never proof of access.
- See the M13 production and Inventory contract in Docs.


## Restaurant layout palette (M12)

- Use `RestaurantLayoutComponentCatalog` as the Restaurant-owned catalog for
  the currently supported schema-v1 kinds. Do not add Restaurant values to
  global POS component enums.
- Use `RestaurantLayoutPalette` with a host-provided area ID, area-local
  millimetre insertion point, ID generator and table-code generator.
- Use `RestaurantLayoutPlacementFactory` to create placements. A table
  placement must atomically include a distinct canonical table ID and its
  seat IDs; the spatial object ID is not the table ID.
- Merge the placement object, table and seats into the host draft as one
  mutation. The host owns persistence, durable uniqueness, tenant/auth scope,
  table-code policy, validation and revisioning.
- Non-table placements must not create table/seat records. Visual duplication
  must clear semantic entity binding; a semantic table duplicate is a separate
  command that allocates new table and seat identities.
- Do not claim drag-to-place preview, cancellation, asset library, background
  editing, import/export or persistence in M12. These are separate milestones.
- Keep palette UI touch-friendly and let the host choose bottom-sheet or
  side-panel placement based on available width.
- See [Restaurant Layout Palette M12](../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_PALETTE_M12.md).
## Recipe units and precision (M14)

- Unit definitions and conversion rules are immutable and versioned. Use the optional ky_fnb_production catalog; do not add a second product or stock unit master.
- Convert only through explicit rules within the same physical dimension. Never infer density, supplier pack size, count-to-weight or mass-to-volume conversions.
- Preserve unknown legacy unit labels until a reviewed mapping exists. Round once at the target unit precision and retain the catalog version with conversion results.
- Inventory adapters must convert planning values to the Inventory owner's decimal/fixed-point representation before committing stock changes.


## Ingredient lot traceability and food safety (M15)

- Commerce Inventory remains the sole authority for physical stock, lot balances, reservations, quarantine, recall, disposal and stock movements. F&B production owns only recipe-to-lot genealogy contracts and FEFO planning over an Inventory-provided snapshot.
- Lot IDs, supplier references, warehouse IDs and product IDs are opaque references. The host must resolve and authorize them in trusted tenant/workspace scope; DTO identifiers are never authorization.
- FEFO candidates must match canonical product, warehouse and unit, be released, have positive available quantity and not be past their hard expiry instant. Quarantined, recalled, depleted and expired lots must never be allocated.
- Sort eligible lots by earliest expiry first; expiry-less lots come last. Break ties by receipt time then stable lot ID for deterministic plans. A plan must fail closed on insufficient quantity and never return a partial allocation as success.
- `bestBeforeAt` is informational quality guidance, not interchangeable with a hard `expiryAt`. Hosts apply the relevant food-safety policy; do not silently treat best-before as expiry.
- Reserve lots atomically with the canonical Inventory ledger and idempotency/outbox boundary. The FEFO planner is advisory against a snapshot; Inventory must revalidate balances, status and expiry inside the reservation transaction.
- Persist production batch ID, recipe revision, product ID, lot ID, warehouse, allocated/used/wasted quantity, unit, timestamps and source reservation so forward and backward recall queries are possible.
- A recall/quarantine event must block new allocations immediately at Inventory authority and trigger host workflows to identify affected open/finished batches and downstream orders. Do not auto-cancel sales or notify customers directly from the F&B package.
- Keep supplier identity, receiving, lot status transitions and physical stock mutation in Commerce Inventory / procurement capabilities. F&B must not add a parallel lot ledger.
- See `Docs/FNB_INGREDIENT_LOT_TRACEABILITY_M15.md`.

## Restaurant layout inspector and command rules (M13)

- Keep Restaurant field descriptors and physical/domain validation in
  `ky_restaurant`; keep generic selection, geometry manipulation and local
  history in `alhambra_layout_editor`.
- Inspector widgets emit typed proposed patches. They must not write directly
  to canonical domain records or persistence.
- Geometry is millimetres and rotation is degrees. Never persist canvas or
  screen pixels.
- Table code, capacity and seat identities are semantic Restaurant data, not
  arbitrary renderer properties. Keep seat IDs consistent with table records.
- A visual duplicate must clear/reject canonical table identity. Semantic
  table duplication must allocate a new table ID, seat IDs and unique code.
- Deleting a visual table placement must not implicitly delete its table,
  seats or reservation references. Require an explicit host/domain policy.
- Keep local visual undo/redo distinct from durable command reversal and audit.
  Persisted reversals are new authorized commands with new revisions.
- Host owns trusted scope, authorization, durable ID/code allocation,
  persistence, optimistic concurrency, audit and publish.
- Do not hard-code universal aisle/clearance rules. Physical policy is
  configurable and findings identify affected objects and severity.
- Until adapter/codec round-trips a property losslessly, keep that property
  read-only; never silently discard it on save.
- See
  `Docs/capabilities/fnb/RESTAURANT_LAYOUT_INSPECTOR_COMMANDS_M13.md`
  for the field, patch, command, validation and acceptance contracts.


## Restaurant layout inspector UI (M13b)

- Use `RestaurantLayoutInspector` for selected-object geometry fields only
  while the current adapter round-trips those fields losslessly.
- The widget emits `RestaurantLayoutGeometryPatch`; host composition merges
  it into the active draft and persists only through a revision-checked
  command boundary.
- Keep table code, capacity and seat count read-only until semantic M13c
  commands exist. Do not add ad-hoc writes to `LayoutNode.properties`.
- Compose the inspector as a side panel on wide screens and a bottom sheet on
  narrow screens; preserve access to the canvas and provide direct numeric
  alternatives to drag gestures.
- Run the focused inspector widget tests and package analyzer; report actual
  results and never infer success from authored tests.


## Restaurant spatial semantic commands (M13c)

- Use `RestaurantSpatialCommandService` for table/seat semantic draft mutations; do not mutate canonical records through renderer or generic editor node properties.
- Every command requires the expected draft revision and a non-empty idempotency key. The service returns a new validated document; it does not persist.
- Bind one command-service instance to one trusted draft scope. The built-in idempotency cache is process-local only; durable idempotency, authorization, tenant scope, optimistic concurrency, audit and atomic persistence belong to the host.
- Inject durable ID/revision generators and host reservation-reference policies. Never assume the package can see active bookings by itself.
- Seat removal and canonical table deletion are blocked unless host policy explicitly approves. A visual placement detach must preserve the table and seat entities.
- Semantic table duplication must create new table, placement and seat IDs and a unique code. Never clone canonical identity.
- Validate the complete returned document before persistence; commit aggregate changes and audit/outbox atomically in the host.
- Focused command tests are authored but must not be reported as passing until package CI executes them.


## Durable realtime replay and cursor invariants (M12)

- A durable cursor is scoped to exactly one trusted tenant/workspace partition.
  Never accept a cursor from another scope or treat an event payload's scope as
  authorization.
- Durable event positions are monotonically increasing within a scope. Replay
  pages must be strictly ordered, bounded, and advance their cursor to the
  final returned event.
- Never silently skip events, jump an expired cursor to the current high-water
  mark, or present a partial page as complete. Signal cursor expiry explicitly
  and require a fresh authorized snapshot before resuming.
- Ephemeral transports may omit durable positions, but must not claim
  gap-free replay or use those events as durable resume checkpoints.
- Keep event journal retention and cursor expiry explicit. A retention policy
  must not delete events still covered by a valid advertised retention window.
- Host owns durable journal implementation, authentication, scope authorization,
  retention, transport offsets, and snapshot/replay orchestration.
## Restaurant spatial validation (M13d)

- Use `RestaurantSpatialValidator` for pure-Dart draft findings; do not duplicate spatial validation inside renderers or generic editor widgets.
- Keep stable rule codes and severity. Findings should include related object/area/floor IDs so the host can focus the shared editor selection.
- All physical dimensions are millimetres. Do not hard-code jurisdictional aisle, door, accessibility or table-size rules; inject explicit host policy.
- AABB checks for rotated objects are conservative approximations. Door approach and pairwise aisle-gap checks are screening heuristics, not accessibility or building-code certification.
- Client `canPublish` is advisory only. The host must revalidate the exact revision on the server during the publish transaction with authorization, reservation reconciliation, audit and outbox.
- Validation must not mutate the spatial document. Distinguish errors/blocking from warnings/info.
- Focused tests are authored but must not be described as passing until CI runs.


## SQLite durable Kitchen sync journal (M13)

- `ky_kitchen_sqlite` owns the optional durable replay adapter; `ky_kitchen` owns only the transport-independent cursor and replay contracts.
- Append full ticket snapshots transactionally with dispatch acceptance and successful ticket transitions. Never write the journal in a post-commit callback.
- The journal is distinct from the dispatch outbox and operator action audit; do not reuse either as a ticket-state event log.
- Scope cursors are monotonically increasing and tenant/workspace isolated. Retention expiry must force a fresh authorized snapshot, never a partial replay.
- See `Docs/FNB_KITCHEN_SQLITE_EVENT_JOURNAL_M13.md`.


## Kitchen durable sync recovery (M14)

- Reuse `KitchenTicketSyncRecoveryRunner` for ordered durable replay; do not duplicate replay loops in UI or transport packages.
- Host owns durable scope-bound checkpoint storage and compare-and-set advancement.
- Apply handlers must be idempotent; checkpoint only after successful application. Recovery is at-least-once.
- Subscribe before replay, buffer sequenced live events, then drain only positions newer than the recovered checkpoint.
- Expired cursors require a fresh authorized snapshot and snapshot-consistent cursor before checkpoint replacement.
- A cursor is not an authorization credential. Surface page-budget and checkpoint-conflict outcomes.


## Kitchen sync session orchestration (M16)

- Compose live transport, durable replay, checkpoint storage and atomic snapshot through `KitchenTicketSyncSession`; do not duplicate its recovery loop in UI or transport adapters.
- Live stream payloads are wake-up notifications only. Reconcile ticket state from the durable journal and advance checkpoints only through the compare-and-set recovery runner.
- Subscribe before initial checkpoint/snapshot recovery. On missing/expired checkpoints, apply a fresh authorized atomic snapshot before replacing the checkpoint.
- After replay, compare the durable high-water cursor and repeat until caught up. Bound notifications and recovery rounds; overflow forces a fresh snapshot.
- Apply snapshot/event callbacks idempotently. Host owns callback transactionality, authorization, durable checkpoint storage, transport lifecycle and retry scheduling.


- Serialize snapshot checkpoint replacement against active recovery workers for the same trusted scope. The M14 replacement port is not a compare-and-set operation; do not run concurrent snapshot resets for one scope.


## Kitchen sync host integration (M17)

- Reuse `AlhambraPlugin.activate/deactivate`, `RuntimeScope`, scoped services and `ServiceDisposable` for lifecycle/resource ownership; do not add a parallel plugin manager or service locator.
- Runtime workspace/plugin IDs are not tenant identities or authorization credentials. The application host resolves authenticated principal and trusted tenant/workspace scope before any Kitchen sync adapter is called.
- Keep one session per authorized scope. Bind transport, replay, atomic snapshot and durable checkpoint adapters to the same host-derived scope; reject mismatches.
- Use `KitchenTicketSyncSession` for recovery orchestration. Live transport messages are wake-up signals; durable journal replay remains authoritative.
- Serialize snapshot checkpoint replacement with a per-scope host lease/lock. M14 snapshot replacement is not CAS; normal event checkpoint advancement still uses CAS.
- Stop and await sessions on plugin deactivation, workspace/scope disposal, logout or authorization revocation. The host owns reconnect scheduling, transport, durable checkpoint storage and scope lease.
- Do not add a generic auth, transport, scheduler or distributed-lock abstraction without an identified existing owner and concrete integration requirement. See [M17 host integration](../../Docs/FNB_KITCHEN_SYNC_HOST_INTEGRATION_M17.md).
## Restaurant accessible editing and arrangement (M13e)

- Reuse the shared `alhambra_layout_editor` alignment, distribution, multi-selection, group resize, snapping, keyboard and semantic-canvas behavior; do not add a Restaurant gesture or arrangement engine.
- Keep persisted Restaurant geometry in millimetres. Shared arrange commands update editor geometry only; pass the result through the Restaurant adapter, domain validator and host revision-checked persistence boundary.
- Treat table/seat IDs and reservation references as canonical domain data. Visual arrangement must not clone, rewrite or detach those identities.
- Keep labeled toolbar controls as the primary touch path and keyboard shortcuts additive. Preserve numeric inspector alternatives for users who cannot drag.
- Canvas-level semantics do not prove full screen-reader navigation. Do not claim complete accessibility until individual object semantics, accessible multi-selection/layer navigation, focus order and platform assistive-technology audits are covered.
- See `Docs/capabilities/fnb/RESTAURANT_LAYOUT_ACCESSIBLE_ARRANGEMENT_M13E.md`.


## Shared layout asset contract (M14a)

- Use `alhambra_layout_core`'s `LayoutAssetReference` and
  `LayoutAssetMetadata` for reusable layout asset identity/metadata. Do not
  create a Restaurant-only asset catalog or another asset ID/version scheme.
- Asset references are immutable and versioned. Never persist binary bytes,
  temporary file paths, signed URLs, public URLs or storage-provider keys in
  spatial documents.
- Keep system/workspace/personal ownership explicit. The host derives trusted
  scope and authorizes every lookup; imported owner metadata is descriptive,
  not proof of ownership.
- Preserve SHA-256 and declared byte length as integrity metadata, but do not
  trust declarations alone: host ingestion must inspect bytes, file signatures,
  quotas, decompression limits and active content before accepting assets.
- Preserve license and provenance metadata through copy/export. Do not assume
  uploaded assets are redistributable or silently strip attribution.
- See `Docs/capabilities/fnb/RESTAURANT_LAYOUT_ASSET_METADATA_M14A.md`.


## Layout shapes and furniture presets (M14b)

- Reuse `alhambra_layout_core`'s platform-neutral `LayoutShapeDefinition`
  and `LayoutCompositeShapeDefinition`; do not add Flutter `Path` or SVG
  parsing to the domain model.
- Restaurant furniture templates belong to the Restaurant capability, while
  generic vector shape primitives belong to layout core.
- Presets are visual templates only. Placing a chair, booth, counter or
  service station must not create a table, seat, order, inventory or workforce
  record. Tables and seats continue through their canonical domain factories.
- Keep physical preset dimensions in millimetres; keep vector path coordinates
  normalized to 0..1. The renderer converts normalized paths to placement
  geometry.
- Custom/imported assets require host registration, versioning, validation and
  authorization. Built-in catalog IDs are stable and versioned.

## Layout asset ingestion safety (M14c)

- Use the shared alhambra_layout_core import policy and versioned asset
  metadata; do not create a Restaurant-specific image upload pipeline.
- Trust inspected file signatures and decoded dimensions, not filenames,
  extensions, client MIME declarations or imported metadata.
- Enforce byte, dimension, pixel and SVG limits before accepting assets.
  Decode with explicit CPU/memory/time bounds to mitigate decompression bombs.
- SVG must be parsed and sanitized with a maintained parser; reject scripts,
  event handlers, foreignObject, external references, unsafe CSS/imports and
  unsafe data URLs. Never fetch remote SVG references during import.
- Keep upload authorization, tenant/workspace ownership, scanning, quotas,
  hashing, storage and delivery in host-injected services.
- Store thumbnails/previews as immutable, hashed asset variants; never embed
  binary bytes, local paths or signed URLs in layout documents.
- Do not claim image rendering is integrated into the shared canvas until
  asynchronous resolution, cache lifecycle, loading/error states and platform
  tests are implemented.
## Typed Inventory receipt source identity (M24)
- When an F&B production output is received as a stock lot, identify it with InventoryReceiptSourceKind.productionBatchOutput, the stable production batch ID and the exact output-line ID.
- Ingredient demand is not a receipt. Continue to use the existing host-injected Inventory reservation/disposition contracts for ingredient reservations, use and waste.
- Do not infer a source line from a supplier reference, recipe name, product ID, lot code or display label. The source aggregate and source-line IDs must be stable business identifiers supplied by the owning capability.
- Keep source references tenant/workspace scoped by the Inventory adapter. F&B does not create a parallel receipt ledger or enforce source uniqueness locally.
- A replay of the same source line is accepted only through the same Inventory idempotency key and identical canonical payload; a second independent receipt for that source line is a conflict requiring reconciliation.


## Inventory reservation boundary (M25)
- Production and kitchen workflows request ingredient availability/reservations through the host-composed Supply Chain Inventory application service; do not update lot reservation balances directly.
- Finished production output receipts use the M24 productionBatchOutput source identity. Ingredient consumption and waste remain disposition/consumption workflows and are not receipt events.
- The SQLite adapter only reserves lots already released by the owning quality/lifecycle workflow. Do not bypass that release policy or create a second F&B stock ledger.
## Kitchen network transport integration (M18)

- Reuse `alhambra_network`'s public `SseClient` contract through the optional `ky_kitchen_network` adapter; do not add an HTTP stack or duplicate SSE parser.
- Treat SSE frames as wake-up notifications only. Durable Kitchen journal replay and atomic snapshots remain authoritative; never apply ticket state or advance checkpoints from transport payloads.
- Bind each adapter to a host-authorized endpoint, trusted scope and fresh host-supplied headers. Reject scope mismatch and credential-bearing URLs; never accept tenant scope from SSE data.
- Keep the network adapter optional and outside `ky_kitchen`'s core dependency graph.
- The existing `SseClient` is an abstraction, not a concrete production HTTP implementation. Host supplies that implementation and owns token refresh, reconnect/backoff, connectivity scheduling and revocation. See [M18 SSE wake-up integration](../../Docs/FNB_KITCHEN_SSE_WAKEUP_M18.md).


## Canonical SSE parsing (M19)

- Reuse `alhambra_network`'s public `SseFrameParser`; do not add a Kitchen-specific SSE parser or parse raw SSE frames in UI/application code.
- The parser handles frame fields only. Concrete HTTP streaming, byte decoding, response validation, auth refresh, cancellation, reconnect/backoff and connectivity remain network-adapter/host responsibilities.
- Kitchen SSE payloads remain wake-up-only; authoritative ticket state comes from the scoped durable journal and checkpoint recovery.
- See `Docs/ALHAMBRA_NETWORK_SSE_M19.md`.


## Concrete SSE transport (M20)

- Reuse `alhambra_network_dio`'s `DioSseClient` implementation of the shared `SseClient` contract; do not add a Kitchen-specific HTTP client or SSE parser.
- The host injects a configured Dio instance when shared networking policies are required and owns its lifecycle. Host supplies fresh authorization headers.
- The adapter validates HTTP 200 and `text/event-stream`, parses frames through `SseFrameParser`, and cancels the underlying request when the subscription ends.
- Do not put credentials in endpoint URLs or expose request headers in errors. Do not treat SSE event IDs/payloads as trusted scope or durable replay cursors.
- Reconnect/backoff/jitter, token refresh, connectivity scheduling and revocation remain host-owned. Kitchen stream messages remain wake-up-only; replay the durable ticket journal for authoritative state.
- See `Docs/ALHAMBRA_NETWORK_SSE_M20.md`.


## Kitchen network adapter validation

- `ky_kitchen_network` reuses Flutter-backed Kitchen exports, so its CI must use the Flutter SDK test harness (`flutter analyze` and `flutter test`) rather than the standalone Dart test runner.
- Keep `packages/alhambra_network` and `packages/alhambra_network_dio` on the standalone Dart toolchain; they are pure Dart packages.


## Atomic and composite package extraction

- Use the atomic → composite → application composition model defined in `Docs/FNB_ATOMIC_COMPOSITE_PACKAGE_ARCHITECTURE_M0.md`.
- Treat `ky_restaurant` and `ky_kitchen` as current composite/compatibility facades, not as proof that every contained model, service or widget belongs in one indivisible package.
- Atomic domain contracts must be pure Dart where possible. Do not let domain packages depend on Flutter, SQLite, Dio, routing, plugin runtime or application shells.
- Atomic UI primitives must have narrow typed inputs/callbacks and reuse `alhambra_ui` for generic controls. F&B owns domain semantics and F&B-specific presentation.
- Composite panels/workflows compose atomic pieces. Workspace and board screens are optional application compositions, not atomic components.
- Keep Restaurant and Kitchen dependency directions independent. `ky_restaurant_kitchen` is a neutral context/correlation bridge; neither capability may import the other's private implementation or UI.
- Extract one proven cohesive slice per milestone. Before moving files, trace public exports, imports, manifests, tests, consumers, routes/providers, generated code and serialized/persisted formats. Add forwarding exports and preserve compatibility until downstream evidence supports retirement.
- Do not create `*_domain` or `*_ui` packages merely to satisfy naming symmetry. Create them only when a pure, independently reusable slice and its dependency boundary are demonstrated.
- Keep adapter packages optional. Host continues to own trusted scope, authorization, persistence lifecycle, routing, plugin activation and concrete integrations.
- Every extraction PR records the owner, reuse rationale, dependency graph, compatibility strategy, test evidence and unresolved risks.



## Shared F&B core and UI separation (M2)

- Separate framework-independent shared contracts into `ky_fnb_domain` (pure Dart). Generic Flutter presentation primitives belong to `packages/alhambra_ui`; `ky_fnb_core` remains a transitional compatibility facade for existing F&B vocabulary and deprecated widget adapters.
- Follow `Docs/architecture/fnb/FNB_CORE_UI_PACKAGE_SEPARATION_M2.md` for classification and migration gates.
- Domain/core must not import Flutter, `alhambra_ui`, widgets, BuildContext, routing, state-management, SQLite, Dio, network or application-shell code.
- Capability UI may consume `ky_fnb_domain` and `alhambra_ui`; it must not own business lifecycle, persistence, authorization or host routing. Do not create a vertical UI package solely to re-export global controls.
- Use the global `AH*` primitives for generic status pills/badges, metric chips and notices. Capability-specific composites must add domain behavior and remain with their owning capability.
- Do not promote Commerce product/catalog, Inventory stock, Finance, Customer/Identity or Workforce data into F&B core. Do not promote Kitchen station/ticket or Restaurant reservation/venue semantics into shared core without proven multi-capability ownership.
- Preserve `package:ky_fnb_core/ky_fnb_core.dart` exports during migration. New pure-Dart consumers must depend on `ky_fnb_domain`, not the compatibility facade.
- Do not duplicate source between packages. Move a canonical implementation once, add forwarding exports/adapters where compatible, and prove tests/serialization/public API behavior before removing old paths.
## Atomic/composite extraction gate (M1)

- Use `Docs/architecture/fnb/FNB_RESTAURANT_KITCHEN_SOURCE_INVENTORY_M1.md` as the current source inventory and candidate register.
- Do not create `ky_restaurant_domain`, `ky_kitchen_domain` or UI packages by symmetry. First prove independent reuse, ownership, dependency closure, consumer reachability, test isolation and release lifecycle.
- `ky_fnb_core` currently depends on Flutter/`alhambra_ui`; a model importing its barrel is not yet suitable for a pure-Dart domain package. Separate the shared-core dependency closure before extracting such models.
- Keep `ky_restaurant` and `ky_kitchen` as compatibility/composition facades while atomic slices are introduced behind stable public barrels.
- Preserve every existing public export until package/app/example consumers, routes/providers/plugin registrations and serialized/persisted formats have been traced. Use forwarding exports for verified migrations.
- First candidate reviews are Kitchen ticket transition/action policy and Restaurant reservation transition policy; candidate status is not approval to move source.
- Record each audited path as Keep, Canonicalize, Migrate, Forward, Freeze or Retire, with source and consumer evidence. Never infer safe retirement from filename similarity or an unused in-repository search result alone.


## Shared F&B domain extraction (M3)

- `modules/fnb/ky_fnb_domain` is the canonical pure-Dart shared vocabulary
  package. Its dependency boundary is Dart SDK only; tests may use Dart test
  tooling. It must not import Flutter, `alhambra_ui`, `ky_fnb_core`, storage,
  network, state management or application-shell packages.
- `FnbDietaryTag` has one canonical implementation in
  `ky_fnb_domain`. The former `ky_fnb_core` source path is a forwarding
  export; do not copy the enum into a second package.
- Preserve `package:ky_fnb_core/ky_fnb_core.dart` and the legacy model path
  during migration. New pure-Dart consumers should import
  `package:ky_fnb_domain/ky_fnb_domain.dart` directly.
- Dietary tags are descriptive metadata, not a complete allergen catalogue,
  food-safety assessment, ingredient declaration or certification evidence.
  `halalFriendly` is not proof of certification.
- Do not move service alerts/context, attention signals, station, menu/recipe
  read models or presentation helpers by analogy. Each needs its own owner,
  import closure and consumer/persistence evidence.
- Do not create `ky_fnb_ui` by symmetry or to duplicate generic `AH*` primitives; reconsider only when a genuinely specialized UI capability has independent consumers and lifecycle evidence.


## Shared Alhambra design-system alignment (M4)

- Inspect `packages/alhambra_ui` before adding any reusable UI component. It is the canonical owner of domain-neutral visual primitives.
- Use the `AH*` prefix and public APIs directly: `AHStatusPill`, `AHStatusBadge`, `AHMetricChip` and `AHInlineNotice`.
- Do not create `Fnb*` wrappers or a vertical UI package merely to rename or forward global primitives.
- F&B owns state-to-visual mapping and genuinely specialized composites such as kitchen ticket/station views and restaurant reservation/floor workflows.
- The historical `FnbStatusPill`, `FnbStatusBadge`, `FnbMetricChip` and `FnbAttentionBanner` remain deprecated compatibility adapters in `ky_fnb_core`; do not add new consumers.
- Create a dedicated F&B UI package only when domain specialization, traced consumers, independent tests/release lifecycle and a justified dependency boundary are demonstrated.
- See `Docs/architecture/fnb/FNB_SHARED_UI_EXTRACTION_M4.md` for the decision and migration policy.


## Status and metric primitive alignment (M6)

- Restaurant owns the meaning and mapping of `RestaurantServiceStatus`; the neutral pill layout belongs to `AHStatusPill` in `packages/alhambra_ui`.
- Use the public `AHStatusPill` options for neutral presentation. `showBorder` defaults to true and `textStyle` is optional; do not add Restaurant-specific options to the global primitive.
- `RestaurantStatusPill` remains a capability-facing composite that maps status to colors/icons and selects compact/standard density while delegating neutral rendering to `AHStatusPill`.
- Keep `RestaurantIconBadge`, `RestaurantSignalChip`, `RestaurantMiniStat` and `RestaurantMetricCard` capability-owned while their sizing, optional-icon, semantic or composite contracts differ from the available global atoms.
- Do not flatten metric cards or accessible value/label compositions into generic chips.
- See `Docs/architecture/fnb/FNB_STATUS_METRIC_PRIMITIVE_ALIGNMENT_M6.md`.
## Kitchen shared primitive migration (M7)

- Kitchen widgets must use `AHStatusBadge`, `AHStatusPill`, `AHMetricChip` and `AHInlineNotice` directly for neutral presentation. Do not add new `FnbStatusBadge`, `FnbStatusPill` or `FnbMetricChip` usages.
- Keep `FnbServiceStatus` to color/icon mapping, ticket timing, station pressure, recipe-production meaning and operator workflow composition in `ky_kitchen`.
- Keep `KitchenTicketActionFeedbackBanner` as a Kitchen semantic composite over `AHInlineNotice`; do not move undo/dismiss behavior or live-region messaging into the global primitive.
- Deprecated F&B wrappers remain exported by `ky_fnb_core` for downstream compatibility; do not remove them without a consumer migration.
- See `Docs/architecture/fnb/FNB_KITCHEN_AH_PRIMITIVE_ALIGNMENT_M7.md`.


## Kitchen operational-board accessibility (M21)

- Explicit semantics labels on station-load cards must expose the complete
  operational summary, not only a subset of the visible metrics. Include active,
  late, ready and item counts plus average-fire context alongside station,
  lead/queue and status.
- When a composite adds an explicit parent label, audit it against every
  visible safety- or workflow-relevant child value so screen-reader users do
  not lose information that sighted operators receive.
- Keep large-text/mobile regression coverage for board composites; do not
  solve text scaling by clipping critical context or by creating duplicate
  generic design-system primitives.
- See
  [F&B Kitchen operational-board accessibility M21](../../Docs/architecture/fnb/FNB_KITCHEN_OPERATIONAL_BOARD_ACCESSIBILITY_M21.md).
## Kitchen accessibility and text scaling (M20)

- Actionable handoff checklist rows must expose the checkbox and its visible
  step label/description as one coherent semantic control.
- Preserve at least a 48×48 logical-pixel checkbox target; do not shrink the
  control with compact visual density or a smaller fixed parent.
- Test checklist interactions at narrow mobile widths and large text scaling.
- Keep workflow-specific labels and verification semantics in `ky_kitchen`;
  do not add generic checkbox or accessibility primitives when Flutter and
  `alhambra_ui` already provide the needed behavior.
## Kitchen board responsive composition (M19)

- Keep KitchenBoardScreen as the canonical responsive composition and
  KitchenBoardOperationalScreen as its durable host-integrated wrapper.
- Preserve the compact vertical layout below the configurable wide breakpoint
  and the bounded side-by-side layout at/above it unless viewport tests and
  operator workflows justify a change.
- Validate narrow mobile, compact tablet and desktop logical viewports in
  widget tests; assert pane order/placement and absence of layout exceptions.
- Do not add a second responsive framework or duplicate station/ticket widgets.
  Reuse existing capability composites and global AH* primitives.


## Kitchen ticket accessibility (M22)

- Explicit ticket-card semantics must retain every ticket item, quantity,
  modifier, dietary label and item-level preparation note, even when the visual
  card limits its preview to a subset. Preserve service alerts and ticket-level
  preparation notes in the same summary.
- Dietary tags are descriptive source context, not a substitute for a full
  allergen catalogue, ingredient declaration or food-safety assessment. Read
  the supplied labels faithfully; do not infer safety or certification.
- Keep Kitchen ticket action buttons at least 48 logical pixels high, including
  primary and secondary/destructive actions, and test at mobile width with
  large text.
- See
  [F&B Kitchen ticket accessibility M22](../../Docs/architecture/fnb/FNB_KITCHEN_TICKET_ACCESSIBILITY_M22.md).


## Kitchen board keyboard and screen-reader navigation (M23)

- Keep station controls and ticket operations in separate FocusTraversalGroup
  boundaries. This preserves a predictable station-pane-then-ticket-pane
  traversal sequence on wide layouts and the same pane sequence on compact
  mobile layouts, rather than allowing spatial traversal to interleave controls
  across columns.
- Mark major pane section titles as semantic headers. Keep visible labels and
  counts available; do not replace them with icon-only or visual-only cues.
- Preserve selected semantics on station and ticket cards and selected state
  on filter controls. Selection is state, not a live announcement.
- Announce discrete operator outcomes through the existing
  KitchenTicketActionFeedbackBanner live region. Do not add a live region to
  the whole board, queue count, elapsed-time labels or controller rebuilds:
  routine refreshes and ticking clocks must not produce repeated speech.
- Test focus-group boundaries and semantic heading flags at mobile and wide
  breakpoints. Keep focus order aligned with the visual pane order.


## Kitchen board focus retention (M24)

- Render repeated station and ticket cards with stable keys derived from their
  immutable domain IDs. Do not use list positions, display labels or mutable
  priority values as keys.
- When priority ordering changes after a queue refresh, preserve the keyed
  ticket subtree so keyboard focus remains attached to the same ticket identity.
- If the focused ticket is removed or becomes non-open, do not transfer focus
  silently to an unrelated ticket. Let normal traversal determine the next
  focus target; any explicit recovery action must be deliberate and tested.
- Keep live announcements limited to changed operator outcomes. Do not add
  live regions to priority ordering, queue refreshes, elapsed-time labels or
  whole-board rebuilds.
- Test a real keyboard Tab focus followed by a priority reorder, and assert
  that the same focused node remains active.


## Kitchen operator feedback and selection announcements

- Keep ticket action outcomes on the existing `KitchenTicketActionFeedbackBanner` backed by `AHInlineNotice`; do not add a second live region for the same outcome.
- Announce a ticket selection only when an operator explicitly selects a different ticket through the board's selection command. Use the board controller's single selection announcement and one screen-level live region so selecting from the queue, dispatch, pacing or service-alert surfaces does not create duplicate announcements.
- Do not announce automatic selection normalization, queue refreshes, time ticks, priority reordering, or routine rebuilds. A cleared explicit selection clears its announcement.
- Selection announcements are feedback, not authorization or a substitute for the selected ticket's semantic state. Preserve the selected state on the ticket card and keep focus behavior governed by the existing identity keys and traversal groups.


## Kitchen selected-ticket lifecycle recovery

- When an update or ticket action removes the selected ticket from the open queue, clear the selected ticket instead of silently choosing the next priority ticket.
- Keep the station scope intact. The operator can choose another ticket in that scope, or deliberately clear/change the station filter to reach another station.
- Announce the prior ticket's closure/removal through the existing single board selection live region and show the same recovery instruction in the empty detail panel.
- Do not move keyboard focus programmatically to an unrelated ticket. Preserve normal traversal and stable identity keys.
- Filter/station changes remain explicit operator actions and may retain their existing preferred-ticket behavior; background data updates and lifecycle transitions must not auto-select a replacement.


## Kitchen ticket lifecycle integration (M27)

- Keep the legal preparation lifecycle covered as one controller-level
  sequence: queued → firing → plating → ready → served.
- A ready ticket with required service context must remain unservable until
  every required handoff verification step is complete.
- Assert both the active queue outcome and the archived handoff audit when a
  ticket closes; action history must preserve the applied transition sequence.
- Reuse the canonical KitchenBoardController, ticket action plan and existing
  handoff verification/audit models. Do not add a parallel lifecycle engine.
- Keep Commerce acceptance/order/payment outside the Kitchen ticket lifecycle;
  Kitchen begins with an accepted-order-derived ticket.
- See
  [F&B Kitchen ticket lifecycle integration M27](../../Docs/architecture/fnb/FNB_KITCHEN_TICKET_LIFECYCLE_INTEGRATION_M27.md).


## Kitchen durable action concurrency (M28)

- Coordinate durable operator actions per immutable ticket ID. Do not use one
  global action lock that prevents independent tickets from progressing.
- Suppress a repeated in-flight action for the same ticket; the durable adapter
  remains authoritative for idempotency and optimistic concurrency.
- Preserve the aggregate `actionInProgress` compatibility signal and use
  `isActionInProgress(ticketId)` when a view needs ticket-scoped state.
- Every completed transition outcome must reconcile against durable ticket
  data. Keep request-generation fencing so older reads cannot overwrite newer
  snapshots.
- Commands must continue carrying the ticket's expected stage and
  `stateVersion`; do not treat client-side in-flight tracking as a replacement
  for server-side authorization, idempotency or stale-state rejection.
- See
  [F&B Kitchen per-ticket action concurrency M28](../../Docs/architecture/fnb/FNB_KITCHEN_PER_TICKET_ACTION_CONCURRENCY_M28.md).


## Durable transition conflict recovery (M29)

- Interpret typed KitchenTicketTransitionOutcome values as operator feedback;
  do not collapse stale-state, idempotency conflict, missing-ticket and
  unavailable outcomes into a generic success/failure message.
- A stale-state result triggers a fresh authoritative board read. Never
  automatically replay the stale command. A later operator attempt is a new
  intent and must receive a fresh command ID and current stage/state version.
- A duplicate result means the idempotent operation was already applied;
  reconcile the board and present it as already applied, not as a new write.
- unavailable and thrown transport errors are uncertain commit outcomes:
  the request may have reached durable storage. Preserve local ticket state,
  tell the operator to refresh/reconcile, and never claim the action definitely
  failed or automatically retry it.
- If an applied result is returned but the follow-up read fails, communicate
  that the write was accepted while the latest state remains unconfirmed.
- Reuse the existing operational-board feedback surface and keep host adapters
  authoritative for scope, authorization, idempotency and optimistic locking.


## Kitchen durable action reconciliation lifecycle (M30)

- Track each ticket action through submitting, reconciling and
  reconciliation-required states. The in-flight lock ends when the network
  operation and its immediate reconciliation attempt finish; unresolved
  reconciliation remains visible as separate state.
- A successful authoritative refresh for the same station resolves completed
  operations waiting for reconciliation. It must not clear an action that is
  still submitting or reconciling.
- Block another action on a ticket while reconciliation is required; provide a
  refresh-required reason. Do not use the stale local snapshot for a new intent.
- Preserve per-ticket independence: one ticket's pending reconciliation must
  not block actions on another ticket.
- Keep the ticket's original station association with the pending operation so
  a refresh of a different selected station cannot incorrectly clear it.
- Do not treat a client lifecycle marker as durable truth. It is a local
  recovery hint; query ports and durable adapters remain authoritative.
- See
  [F&B Kitchen durable action reconciliation lifecycle M30](../../Docs/architecture/fnb/FNB_KITCHEN_DURABLE_ACTION_RECONCILIATION_LIFECYCLE_M30.md).


## Kitchen real-time synchronization (M31)

- Treat live transport messages as wake-up notifications; recover committed changes from the authorized durable journal rather than trusting unordered or incomplete transport payloads.
- Synchronization results must report the latest recovered cursor, not the cursor captured before replay or before an expired-cursor snapshot replacement.
- Snapshot rows and their journal cursor must represent one atomic committed view. Replace a checkpoint only after the snapshot has been applied successfully.
- Replay is at-least-once and checkpoint advancement is compare-and-set. Apply handlers must be idempotent; scope mismatch, stale positions, cursor expiry and checkpoint conflicts must remain explicit outcomes.
- Buffer overflow requires an authoritative snapshot recovery; do not silently drop notifications and claim the session is live.
- Host adapters own transport, authentication, trusted-scope authorization, durable journal and checkpoint persistence. Kitchen owns orchestration only.
- See [F&B Kitchen real-time synchronization cursor reporting M31](../../Docs/architecture/fnb/FNB_KITCHEN_REALTIME_SYNCHRONIZATION_CURSOR_REPORTING_M31.md).


## Kitchen serialized sync session lifecycle (M34)

- Serialize `start`, `stop`, `reconnect` and `dispose` transitions per session instance; do not allow overlapping subscription generations.
- Keep internal lifecycle transition methods separate from public queued methods so reconnect/dispose never await a nested operation behind their own lifecycle gate.
- Disposal must fence callbacks and reject new starts/reconnects synchronously before queued teardown; drain already-registered recovery before completing disposal.
- Reject new synchronization after stop has begun. Existing in-flight durable recovery may finish, but stop must drain it before returning.
- Keep cross-instance trusted-scope checkpoint serialization in host/durable adapters; the session gate is instance-local only.
- See [F&B Kitchen serialized sync session lifecycle M34](../../Docs/architecture/fnb/FNB_KITCHEN_SERIALIZED_SESSION_LIFECYCLE_M34.md).

## Kitchen transport recovery and health (M33)

- Transport `onError` and `onDone` must move an active session to `disconnected`; never report `live` while its notification transport is known to be down.
- Reconnect is single-flight and must subscribe before reconciling the scope-wide durable journal. A replacement session becomes `live` only after authoritative replay/snapshot reconciliation succeeds.
- Do not add automatic retry loops or timers to `ky_kitchen`; host composition owns connectivity policy, retry cadence and backoff.
- Keep transport health distinct from durable journal failure. A replay failure remains `failed`, and transport recovery alone is not proof of synchronization.
- See [F&B Kitchen transport recovery and health visibility M33](../../Docs/architecture/fnb/FNB_KITCHEN_TRANSPORT_RECOVERY_HEALTH_M33.md).

## Kitchen synchronization lifecycle hardening (M32)

- Durable synchronization and its checkpoint are trusted-scope-wide. Do not pass a station filter to the transport or snapshot adapter when advancing a scope checkpoint; filtered snapshots can omit other stations' changes.
- Station filtering belongs to the board/controller projection. Keep the session's stationId parameters only as compatibility inputs unless a future design introduces independently keyed station checkpoints and proves atomicity.
- Reconnect must drain the old subscription and in-flight recovery before creating a replacement subscription. Never allow two lifecycle generations to race snapshot application or checkpoint replacement.
- Disposal must fence new starts and transport callbacks before awaiting teardown; stop must finish in a deterministic stopped state.
- See [F&B Kitchen synchronization lifecycle hardening M32](../../Docs/architecture/fnb/FNB_KITCHEN_SYNCHRONIZATION_LIFECYCLE_HARDENING_M32.md).


## Kitchen cross-instance synchronization coordination (M35)

- A session lifecycle queue protects only one session object. It does not
  serialize another session, isolate, process or worker using the same scope.
- When multiple sessions can recover the same trusted scope, inject one shared
  `KitchenTicketSyncScopeCoordinator` into all of them. It must serialize the
  complete snapshot/replay/apply/checkpoint recovery transaction by scope.
- For multi-process or multi-worker deployments, the coordinator must be
  backed by a distributed/database primitive with lease expiry, crash recovery
  and bounded acquisition. Never substitute a static or isolate-local mutex.
- If no coordinator is injected, adapters must independently provide
  equivalent transactional atomicity and idempotent apply semantics; the
  session does not claim cross-instance exclusion.
- See
  [F&B Kitchen cross-instance synchronization coordination M35](../../Docs/architecture/fnb/FNB_KITCHEN_CROSS_INSTANCE_COORDINATION_M35.md).


## Durable lease fencing adoption (M36)

- Reusable scope lease primitives live in `packages/alhambra_services`, not in F&B-specific packages.
- A coordinator lock alone is insufficient: every protected write must receive and atomically enforce the current monotonic fencing token.
- The current M35 Kitchen session contract does not yet propagate a fence through apply/checkpoint adapters. Do not claim stale-worker safety until that integration is complete and tested.
- No Numou lease REST endpoint is assumed. Use Numou as the default backend only after a reviewed, versioned service contract exists; alternative backend adapters remain injectable.
- See [Durable scope lease coordination M36](../../Docs/architecture/DURABLE_SCOPE_LEASE_COORDINATION_M36.md).
