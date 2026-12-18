# F&B module consolidation baseline (M0)

**Status:** architecture and source-layout baseline; no source migration or
runtime behavior change is authorized by this document.

## Objective

Consolidate the Alhambra F&B modules into a reusable, capability-aware family
for restaurant, kitchen, café/coffee, bakery, catering, cloud kitchen and
hospitality products. The family must compose existing Alhambra capabilities
rather than fork Commerce, POS, Payment, Inventory, Finance, Customer,
Identity or application-shell ownership.

## Verified repository inventory

The current `main` tree contains:

| Path | Evidence / current role | Initial disposition |
|---|---|---|
| `modules/fnb/ky_fnb_core` | Flutter package; shared attention/service/menu/recipe/station models and widgets; tests cover summaries, recipe production and signals | **Keep / Canonicalize** shared F&B vocabulary; audit Flutter-free domain split separately. |
| `modules/fnb/ky_restaurant` | Flutter package; modular `src/controllers`, `models`, `repositories`, `services`, `widgets`, routes and demo snapshot; large public barrel | **Keep / Refactor** restaurant operations; split only after API and consumer evidence. |
| `modules/fnb/ky_restaurant/legacy` | Archived menu, deep menu, restaurant, self-service and table prototypes | **Freeze** pending route/import/persistence/consumer trace; no deletion authorized. |
| `modules/fnb/ky_kitchen` | Flutter package; modular `src/controllers`, `models`, `screens`, `widgets`; also older top-level screens/providers and large files | **Keep / Migrate / Forward** after full consumer and persistence trace. |
| `modules/fnb/restaurant` | Separate older repository/service/widget tree | **Audit / Forward** only after package API and consumer mapping. |
| `modules/coffee` | Legacy coffee module with large `cof_main.dart`, `cof2.dart` and model folder | **Freeze / Audit** as optional coffee-specific extension; no dependency from F&B core. |
| `modules/commerce` | Product, Catalog, Cart, Checkout, Order, POS, Inventory and hardware capabilities | **Reuse** through contracts; do not clone transaction or stock ownership. |
| `modules/finance` | Finance/Accounting capability family | **Reuse** for financial truth; F&B reporting must not post its own ledger. |

Package README files identify modular APIs and legacy migration candidates.
This is a verified directory/API inventory, not a complete AST/import/route/
provider/persistence graph. The full source-consumer graph remains an explicit
M1 gate.

## Observed consolidation risks

1. **Multiple restaurant roots:** `ky_restaurant` and
   `modules/fnb/restaurant` both contain restaurant-oriented repositories,
   services and widgets. Their semantic overlap and active consumers are not
   yet proven.
2. **Legacy and modular kitchen implementations coexist:** `ky_kitchen/lib`
   has older top-level files such as `customer.dart`, `menu.dart`,
   `room_layout.dart`, `room_reserv.dart`, `staff_assignment.dart`,
   supplier files, screens, models and providers alongside the newer `src/`
   API. Several old files are very large.
3. **Duplicate ownership candidates:** kitchen's old `order.dart`,
   `recipe.dart`, `recipe_ingredient.dart` and `inventory_item.dart`
   coexist with canonical Commerce order/Inventory ownership and shared F&B
   recipe models. Their usage and persisted formats must be traced before
   migration.
4. **Shared core includes presentation:** `ky_fnb_core` currently depends on
   Flutter and exports widgets as well as models. A pure-Dart domain package
   may be useful, but only after dependency/consumer review proves the
   extraction boundary.
5. **Large public API surface:** restaurant's barrel exports a broad set of
   workspace, reservation QR, presentation and controller types. API
   stabilization and grouping are needed; splitting every folder into a
   package would make composition worse.
6. **Coffee is isolated and legacy-shaped:** the coffee module should become
   an optional extension, not a required dependency or competing restaurant
   implementation.
7. **Plugin readiness is unverified:** package manifests and README examples
   do not prove implementation of Alhambra plugin metadata, activation,
   partial-failure cleanup, deactivation, host-injected ports or standalone
   host composition.

## Target capability map

| Capability | Canonical responsibility | Dependencies |
|---|---|---|
| F&B Core | Shared F&B value types, dietary/allergen context, operational signal vocabulary and cross-surface contracts | Alhambra neutral foundations only |
| Restaurant | Venue service, floor, tables, seating, dining sessions and service coordination | F&B Core; optional Commerce/Customer ports |
| Menu | Menu books, categories, sellable item references, variants/modifiers, availability and channel presentation | Commerce Product/Catalog; F&B Core |
| Reservation | Booking, waitlist, arrival, seating allocation and communication | Restaurant; optional Customer |
| Kitchen | Preparation tickets, stations, firing, pacing, dispatch and handoff | F&B Core; Commerce Order read/command contracts |
| Recipe & Production | Recipe composition, ingredient requirements, yield, production instructions and costing projections | F&B Core; Inventory/Finance ports |
| Catering | Event/package operations, quote coordination, production and fulfillment | Customer, Commerce, Inventory, Finance and optional Logistics |
| Coffee & Bakery | Brew/batch/bakery-specific extension workflows | F&B Core; optional Menu/Kitchen/Inventory |
| F&B Reporting | Read-only operational and commercial projections | Host-provided data from F&B, Commerce, Inventory and Finance |

This is a logical ownership map, not a package creation mandate. Reservation
may remain within Restaurant; Menu and Recipe may remain sub-capabilities
until independent adoption and release boundaries are demonstrated.

## Cross-capability invariants

- Commerce Order is the canonical sale/order lifecycle. An F&B order context
  must reference it, not replace it.
- A kitchen ticket is a preparation work item correlated to an accepted order
  or production request. It is not a sale, cart, payment or inventory record.
- Payment owns payment state and outcomes; POS owns register/cashier behavior.
- Inventory owns stock ledger, reservations, consumption, waste and movements.
  F&B can calculate demand and request commands through a host port.
- Finance owns accounting and financial truth. F&B can expose sales/food-cost
  projections but cannot create a parallel ledger.
- Recipe ingredient quantities and costing are not stock movements or journal
  postings.
- Customer and Identity own their master records. F&B stores scoped references
  and operational context.
- The host owns persistence, tenant/workspace/principal scope, authorization,
  routing, plugin activation and external service adapters.
- Cross-module commands require explicit outcomes, correlation and idempotency
  semantics. Retried order-to-kitchen dispatch must not create duplicate tickets.

## Composition profiles

| Product | Suggested composition |
|---|---|
| Kitchen display only | Kitchen + F&B Core + host ticket feed |
| Restaurant operations | Restaurant + Reservation + Kitchen + selected Commerce/Customer ports |
| Restaurant POS | Commerce POS + Product/Catalog + Order/Checkout + Payment + Inventory + optional Restaurant/Kitchen |
| Coffee shop | Commerce POS + Menu + Kitchen + optional Coffee/Beverage extension |
| Cloud kitchen | Commerce Order + Menu + Kitchen + Inventory + delivery integration |
| Catering | Catering + Customer + Commerce Order/Checkout + Inventory + Finance + optional Logistics/Workforce |
| F&B analytics | F&B reporting/read models + host-provided operational and financial projections |

The host may consume capability ports without adopting the default UI.
Restaurant workspace, kitchen display, cashier, customer ordering and Admin
screens are distinct presentation contributions and may use different layouts.

## Milestones and gates

### M0 — Inventory and ownership baseline (this document)

- Record current packages, legacy trees and cross-capability ownership.
- Add F&B family guide and local contributor guardrails.
- Index documentation without expanding root README.
- No source deletion, package movement, API rename or persisted-data change.

### M1 — Complete source and consumer evidence

- Build source/import/export/part graph across all F&B roots and relevant
  Commerce, Finance, Inventory, Customer and Hardware modules.
- Inventory route names/deep links, provider registration and app consumers.
- Inventory serialized models, LocalDB keys, JSON fields, QR payloads,
  workspace preferences and generated files.
- Classify each overlapping path: Keep, Canonicalize, Migrate, Forward, Freeze
  or Retire. Identify exact compatibility and data migration gates.

### M2 — Canonical domain contracts and API stabilization

- Define order context, kitchen ticket, production batch, menu reference,
  recipe, ingredient demand and service context as distinct contracts.
- Remove duplicate type ownership only after M1 evidence; preserve forwarding
  exports and serialization compatibility.
- Evaluate pure-Dart F&B domain extraction separately from Flutter widgets.
- Keep plugin contracts narrow and host-injected.

### M3 — Restaurant/Kitchen host integration

- Replace demo-only/default global state with host-injected immutable read
  snapshots and explicit command ports.
- Implement tenant-scoped authorization at the host boundary, idempotent
  order-to-kitchen dispatch, legal state transitions and stale-revision checks.
- Verify plugin lifecycle only if/when real plugin implementations are added.

### M4 — Legacy UI and persistence migration

- Migrate restaurant and kitchen screens incrementally to the canonical APIs.
- Preserve route/deep-link compatibility and legacy storage until verified
  non-destructive migration and rollback evidence exists.
- Keep mobile-first operator workflows and provide desktop/web adaptations
  without requiring every device integration.

### M5 — Optional vertical extensions

- Add Catering, Coffee and Bakery as independently selectable extensions.
- Add reporting/read models and integration examples.
- Publish package/release and host conformance evidence for each supported
  capability.

## Validation requirements

For each affected package run formatter, analyzer and package tests in its
actual Flutter workspace. Add cross-package tests for shared core consumers,
host composition tests without the legacy app, and workflow tests for
order-to-kitchen idempotency, ticket transition legality, scope isolation and
stale revisions. Persisted-data migrations require fixtures, read-back
verification, conflict handling and rollback strategy.

## Explicit limitations of M0

No complete import/provider/route/persistence graph, external consumer
inventory, runtime database inspection, standalone application build or
physical-device validation is claimed. No Dart/Flutter commands were executed
as part of this GitHub-only documentation milestone. These are M1/M3/M4
evidence gates, not assumed successes.
