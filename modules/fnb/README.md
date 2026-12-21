# Food & Beverage (F&B) capability family

The F&B family composes reusable Alhambra capabilities for restaurant, café,
coffee, bakery, catering and hospitality products. It is a vertical/product
family, not a second owner of Commerce, Payment, Inventory, Finance, Customer,
Identity or generic application-shell domains.

## Current source map

| Area | Current role | Direction |
|---|---|---|
| `ky_fnb_domain/` | Pure-Dart shared F&B vocabulary | Canonical framework-independent contracts only. |
| `ky_fnb_core/` | Transitional shared model and UI compatibility facade | Preserve legacy imports; new domain/UI consumers use the dedicated packages. |
| `ky_restaurant/` | Restaurant workspace, floor, reservations, menu and operational UI | Keep restaurant-specific workflows; consume shared F&B and Commerce contracts through ports. |
| `ky_kitchen/` | Kitchen board, tickets, stations, handoffs and production UI | Keep kitchen execution and preparation workflow; do not own Commerce orders, inventory or duplicate recipe records. |
| `ky_restaurant_kitchen/` | Optional Restaurant-to-Kitchen context and ticket-link contracts | Keep cross-capability references here; neither Restaurant nor Kitchen imports the other. |
| `ky_fnb_production/` | Optional recipe scaling and Inventory command contracts | Keep production planning separate from F&B Core; Inventory remains stock authority. |
| `restaurant/` | Older restaurant repositories, services and widgets | Treat as a legacy migration source; trace imports and persistence before forwarding, moving or retiring. |
| `../coffee/` | Legacy coffee-specific app/module source | Audit as a specialized F&B contribution; do not make it a dependency of restaurant or F&B core. |

A package name or directory is not proof of plugin readiness. The current
packages expose Dart/Flutter APIs, but their runtime plugin registration,
host-injected service boundaries and standalone composition must be verified
before claiming they are independently installable plugins.

## Capability ownership

- **F&B Core:** shared F&B vocabulary, service context, dietary tags, attention
  signals, menu/recipe references and cross-surface operational summaries.
- **Restaurant:** venue service configuration, floor zones, tables, seating,
  dining sessions and restaurant-specific operational coordination.
- **Menu:** sellable menu presentation, categories, variants, modifiers,
  availability windows and channel visibility. Product/Catalog remains the
  Commerce source of truth for sellable product identity and catalog data.
- **Reservation:** booking lifecycle, waitlist, arrival, seating allocation and
  reservation communications. Keep it within Restaurant until independent
  adoption and lifecycle justify extraction.
- **Kitchen:** preparation tickets, station routing, firing, pacing, dispatch,
  handoff verification and kitchen operator workflow.
- **Recipe & Production:** recipe composition, ingredient quantities, yield,
  production instructions and recipe costing contracts. Inventory remains the
  source of truth for stock and movements; Finance owns financial records.
- **Catering:** event/package planning, quotation coordination, production
  batches, delivery and fulfillment. Reuse Commerce ordering, Customer,
  Inventory, Finance and logistics capabilities.
- **Coffee & Bakery:** optional specialized workflows (for example brew
  recipes, roast/batch tracking, bakery production and waste). These extend
  common F&B concepts and must not fork restaurant or kitchen core.

These are logical capabilities, not a mandate to create a package for every
row. Split only when domain ownership, dependency direction, independent
adoption, test isolation or release lifecycle requires it.

## Cross-capability boundaries

- Commerce Product/Catalog owns sellable product identity and catalog.
- Commerce Cart/Checkout/Order owns cart, checkout and canonical order
  lifecycle. Restaurant orders are contextualized Commerce orders.
- POS owns register, cashier, shift and terminal operations; restaurant
  service may use POS but must not embed another cashier/checkout engine.
- Payment owns payment authorization/capture/refund outcomes.
- Inventory owns stock ledger, reservations, recipes' stock consumption
  integration and stock movements. F&B may provide ingredient demand or
  consumption commands through an explicit contract.
- Finance owns accounting, tax policy records and financial truth. F&B may
  supply operational facts, not create a second ledger.
- Customer/Identity own customer and principal identity. F&B stores scoped
  references and service-specific context, not duplicate master records.
- Host owns persistence adapters, trusted tenant/workspace/principal scope,
  authorization, routing, feature activation and deployment configuration.

Kitchen tickets are preparation work derived from an accepted order or other
authorized production request. They are not another sale or payment. A kitchen
state transition must not silently settle an order or mutate inventory without
an explicit host command and outcome.

- `ky_kitchen_sqlite/` is an optional durable adapter for the kitchen dispatch
  transaction/outbox ports. It is not a mandatory dependency of
  `ky_kitchen`; hosts may instead provide another database adapter.

## Supply Chain Inventory domain package

The canonical pure-Dart Inventory lot read contracts and exact quantity type are in [`alhambra_supply_chain_inventory_domain`](../../packages/alhambra_supply_chain_inventory_domain/README.md). F&B production consumes these through a host adapter; the F&B packages do not own lot persistence, stock balances or reservations. See [M17 domain foundation](../../Docs/SUPPLY_CHAIN_INVENTORY_DOMAIN_M17.md).

## Product composition profiles

- **Restaurant POS:** Commerce POS + Product/Catalog + Order/Checkout +
  Payment + Inventory + Restaurant + Kitchen (optional).
- **Kitchen display:** Kitchen + F&B Core + host-provided ticket feed; no
  restaurant workspace, cashier or full Commerce UI required.
- **Restaurant operations:** Restaurant + Reservation + Kitchen + Customer
  references + selected Commerce read/command ports.
- **Coffee shop:** Commerce POS + Menu + Kitchen + optional Coffee/Beverage
  workflows.
- **Cloud kitchen:** Commerce Order + Menu + Kitchen + Inventory + delivery
  integration; no floor/table capability required.
- **Catering:** Catering + Customer + Commerce Order/Checkout + Inventory +
  Finance + optional logistics/workforce.
- **F&B analytics:** read-only operational and commercial projections; no
  duplicated write-side domain.

Each host chooses only the capabilities it needs. UI is optional: a host can
consume F&B ports without adopting the default screens.

## Migration and compatibility policy

1. Preserve existing package names, public barrels, routes and serialized
   formats while inventory and consumer tracing are incomplete.
2. Mark canonical ownership before moving a type. Do not duplicate a type to
   avoid a dependency; introduce a narrow contract or host adapter instead.
3. Keep legacy import paths as forwarding exports only after the canonical
   target and downstream consumers are verified.
4. Do not delete old kitchen or restaurant screens/providers merely because a
   modular replacement exists. Trace routes, providers, generated files,
   persisted keys, tests and external consumers first.
5. Keep demo fixtures out of production providers and never present demo data
   as live operational state.
6. Treat migration of persisted restaurant, reservation, QR, kitchen-ticket
   and workspace-preference data as a separate, verified, non-destructive
   operation.

## Reuse-first rule

F&B implementations must reuse existing Alhambra capabilities before adding
new code. See [repository-wide module rules](../AGENTS.md) and
[F&B-specific agent rules](AGENTS.md). In particular, Commerce owns the sale,
Inventory owns stock movements, Finance owns financial truth, Customer/Identity
own master identities, and the host owns authorization and persistence
composition. A PR adding an F&B feature must document the existing modules
inspected and the canonical owners reused.

## Local packages

- [Shared F&B core](ky_fnb_core/README.md)
- [Restaurant operations](ky_restaurant/README.md)
- [Kitchen operations](ky_kitchen/README.md)
- [Optional Restaurant-to-Kitchen integration](ky_restaurant_kitchen/README.md)
- [Optional Recipe Production package](ky_fnb_production/README.md)
- [F&B consolidation baseline](../../Docs/FNB_MODULE_CONSOLIDATION_M0.md)
- [F&B source audit M1](../../Docs/FNB_MODULE_CONSOLIDATION_M1.md)
- [Kitchen host acceptance M5](../../Docs/FNB_KITCHEN_HOST_ACCEPTANCE_M5.md)
- [Kitchen SQLite persistence M6](../../Docs/FNB_KITCHEN_SQLITE_PERSISTENCE_M6.md)
- [Durable Kitchen ticket actions M7](../../Docs/FNB_KITCHEN_DURABLE_TICKET_ACTIONS_M7.md)
- [Operational Kitchen Board M8](../../Docs/FNB_KITCHEN_OPERATIONAL_BOARD_M8.md)
- [Optional Kitchen SQLite adapter](ky_kitchen_sqlite/README.md)
- [Restaurant-to-Kitchen integration M11](../../Docs/FNB_RESTAURANT_KITCHEN_INTEGRATION_M11.md)
- [Menu, Recipe and Inventory integration M12](../../Docs/FNB_MENU_RECIPE_INVENTORY_INTEGRATION_M12.md)
- [Recipe Production and Inventory Operations M13](../../Docs/FNB_RECIPE_PRODUCTION_INVENTORY_OPERATIONS_M13.md)
- [Supply Chain Inventory handoff M16](../../Docs/FNB_SUPPLY_CHAIN_INVENTORY_HANDOFF_M16.md)
- [Recipe Units and Quantity Precision M14](../../Docs/FNB_RECIPE_UOM_PRECISION_M14.md)
- [Recipe Production and Inventory Operations M13](../../Docs/FNB_RECIPE_PRODUCTION_INVENTORY_OPERATIONS_M13.md)
- [Optional Recipe Production package](ky_fnb_production/README.md)

## Validation

For a package change, run its own formatter, analyzer and tests in the actual
Flutter workspace. Also run relevant cross-package tests and host composition
tests. A package-level test does not prove standalone app, plugin lifecycle,
database durability or native-platform readiness.


## Restaurant spatial layout

- [Restaurant layout builder architecture](../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_ARCHITECTURE.md)
- [Restaurant layout builder roadmap](../../Docs/migrations/fnb/RESTAURANT_LAYOUT_BUILDER_ROADMAP_M0.md)
- [Restaurant layout builder repository audit M1](../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_AUDIT_M1.md)

The audit identifies alhambra_layout_core as the existing shared-core candidate and confirms that current Restaurant floor-zone models are operational summaries, not editable geometric floor plans. Do not create a third editor or infer physical table/seat geometry from aggregated demo data.


### Restaurant spatial layout

- Spatial domain contracts and schema-v1 codec live in `ky_restaurant/lib/src/spatial/` and use `alhambra_layout_core` for geometry primitives.
- Coordinates are millimetres in persisted Restaurant documents; convert canvas/screen pixels only in the editor adapter.
- Table/seat IDs are semantic Restaurant identities and must never be derived from editor node IDs.
- Existing service-zone summaries remain unchanged; link them explicitly from an area when needed.
- See [Restaurant layout builder architecture](../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_ARCHITECTURE.md), [repository audit](../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_AUDIT_M1.md) and [roadmap](../../Docs/migrations/fnb/RESTAURANT_LAYOUT_BUILDER_ROADMAP_M0.md).


### Restaurant spatial layout integration

- The Restaurant-owned spatial domain and schema-v1 codec live in
  `ky_restaurant/lib/src/spatial/`.
- `RestaurantLayoutDocumentAdapter` bridges one area at a time to the shared
  `alhambra_layout_core` `LayoutDocument` / `LayoutNode` contracts.
- Persisted geometry uses millimetres: area bounds are floor-local and object
  bounds are area-local. Editor node identity remains separate from table ID.
- The adapter is not a renderer or persistence implementation. Host owns draft
  saves, durable revisions, authorization and publishing.
- See [Restaurant layout builder audit](../../Docs/capabilities/fnb/RESTAURANT_LAYOUT_BUILDER_AUDIT_M1.md)
  and [Restaurant layout roadmap](../../Docs/migrations/fnb/RESTAURANT_LAYOUT_BUILDER_ROADMAP_M0.md).



- `ky_fnb_production/` adds optional recipe planning, unit conversion and lot-traceability contracts; Commerce Inventory remains authoritative for stock and lots.

- [Kitchen SQLite durable event journal M13](../../Docs/FNB_KITCHEN_SQLITE_EVENT_JOURNAL_M13.md)


## Kitchen sync recovery session (M16)

The optional `ky_kitchen` session contract composes live notifications,
durable journal replay, compare-and-set checkpoints and atomic snapshots.
See [Kitchen sync session M16](../../Docs/FNB_KITCHEN_SYNC_SESSION_M16.md).

M24 typed receipt source identity: finished production output uses the stable production batch ID and output-line ID; ingredient demand remains a reservation/consumption workflow. See [Supply Chain Inventory M24](../../Docs/SUPPLY_CHAIN_INVENTORY_SOURCE_IDENTITY_M24.md).


## Shared design system boundary

F&B screens and widgets consume the canonical shared UI foundation in [`packages/alhambra_ui`](../../packages/alhambra_ui/README.md). Generic controls and visual primitives must not remain F&B-owned merely because they were first developed for Kitchen or Restaurant. F&B retains domain-to-visual mappings and workflow compositions (ticket cards, station boards, reservation/floor surfaces); shared Alhambra UI owns domain-neutral controls and tokens. See [F&B design-system extraction M1](../../Docs/capabilities/fnb/FNB_DESIGN_SYSTEM_EXTRACTION_M1.md) for the inventory, ownership matrix and migration gates.


## Atomic and composite package architecture

Restaurant and Kitchen are independently selectable capabilities. Their current packages remain compatibility-preserving composite facades while atomic domain and UI seams are extracted incrementally. Use the atomic → composite → application composition model; keep persistence/network adapters and Restaurant-to-Kitchen integration optional and orthogonal. The target package map, dependency direction, extraction sequence and acceptance gates are documented in [F&B Atomic and Composite Package Architecture M0](../../Docs/FNB_ATOMIC_COMPOSITE_PACKAGE_ARCHITECTURE_M0.md). No package split or source move should proceed without a consumer, import, route, persistence and serialization audit.



## Shared F&B domain and UI separation

The [F&B Core/UI package separation M2](../../Docs/architecture/fnb/FNB_CORE_UI_PACKAGE_SEPARATION_M2.md) defines the staged separation of pure-Dart shared contracts (`ky_fnb_domain`) from Flutter-dependent compatibility APIs. Generic visual primitives remain in `packages/alhambra_ui`; F&B does not create a duplicate UI package without verified specialization. Restaurant and Kitchen remain independently owned composite capabilities.
## Atomic/composite source inventory (M1)

The [Restaurant and Kitchen source/dependency inventory M1](../../Docs/architecture/fnb/FNB_RESTAURANT_KITCHEN_SOURCE_INVENTORY_M1.md) records the current package graph, public surfaces, source-size snapshot, candidate atomic domain/UI slices and compatibility gates. It deliberately makes no source moves: the shared F&B core still has a Flutter dependency, and the public consumer/persistence trace must precede extraction.


## Pure-Dart domain and Flutter UI separation

- [Pure-Dart shared F&B domain](ky_fnb_domain/README.md) owns only verified,
  framework-independent shared vocabulary. The first canonical value,
  `FnbDietaryTag`, is extracted there; new pure-Dart consumers should depend
  on `ky_fnb_domain`.
- [Shared F&B core](ky_fnb_core/README.md) remains a transitional compatibility
  facade for existing model and widget exports. It is not the pure domain
  layer.
- Generic domain-neutral presentation primitives are owned by `packages/alhambra_ui` and use the `AH*` API. F&B retains domain mapping and workflow-specific composites; a separate F&B UI package is deferred until genuine specialization and consumer evidence justify it.
- See [M3 pure-Dart domain extraction](../../Docs/architecture/fnb/FNB_PURE_DART_DOMAIN_EXTRACTION_M3.md)
  and [M4 shared UI alignment](../../Docs/architecture/fnb/FNB_SHARED_UI_EXTRACTION_M4.md).


## Shared design-system alignment

- See [F&B Alhambra UI consumer audit M5](../../Docs/architecture/fnb/FNB_ALHAMBRA_UI_CONSUMER_AUDIT_M5.md) for verified global primitive migrations and capability-owned widgets retained after behavior/API comparison.
- See [F&B status and metric primitive alignment M6](../../Docs/architecture/fnb/FNB_STATUS_METRIC_PRIMITIVE_ALIGNMENT_M6.md) for the Restaurant `AHStatusPill` composition and the explicit non-migration decisions for other status/metric components.
- [F&B Alhambra UI consumer audit M5](../../Docs/architecture/fnb/FNB_ALHAMBRA_UI_CONSUMER_AUDIT_M5.md) records verified global primitive migrations and capability-owned widgets retained after behavior/API comparison.
- [F&B status and metric primitive alignment M6](../../Docs/architecture/fnb/FNB_STATUS_METRIC_PRIMITIVE_ALIGNMENT_M6.md) records Restaurant's `AHStatusPill` composition and retained domain status mapping.
- [Kitchen status and metric primitive alignment M7](../../Docs/architecture/fnb/FNB_KITCHEN_AH_PRIMITIVE_ALIGNMENT_M7.md) records direct Kitchen composition with `AHStatusBadge`, `AHStatusPill` and `AHMetricChip`.
- Generic visual primitives use the global `AH*` API. F&B owns domain mapping and genuinely specialized workflow composites; do not add duplicate F&B atoms or a vertical UI package by symmetry.
