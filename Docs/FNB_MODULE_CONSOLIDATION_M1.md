# F&B source audit (M1)

**Status:** initial source/API/dependency audit from the repository's current
GitHub tree. This is a partial M1 evidence record, not authorization to delete
or move legacy code. Full import/provider/route/persistence/consumer tracing and
local Flutter validation remain open.

## Reuse-first engineering rule

F&B is not a silo. Every change must inspect and reuse existing Alhambra
capabilities before adding new code. Repository-wide requirements are in
[`modules/AGENTS.md`](../modules/AGENTS.md); F&B-specific requirements are in
[`modules/fnb/AGENTS.md`](../modules/fnb/AGENTS.md).

A new implementation is justified only after identifying the canonical
existing owner, the public API/contract reviewed, the actual gap, why
configuration/composition/adapter is insufficient, and the new ownership
boundary. Never clone a capability simply because its current API is
inconvenient.

## Verified package dependency facts

The following are directly visible in package manifests on the audited branch:

| Package | Direct dependencies | Current implication |
|---|---|---|
| `modules/fnb/ky_fnb_core` | Flutter SDK | Shared models and widgets currently live in one Flutter package; pure domain extraction is a question, not an assumed requirement. |
| `modules/fnb/ky_restaurant` | Flutter SDK; path dependency on `../ky_fnb_core` | Restaurant composes shared F&B core but declares no direct Commerce, Inventory, Finance, Customer or plugin API dependency. |
| `modules/fnb/ky_kitchen` | Flutter SDK; path dependency on `../ky_fnb_core` | Kitchen composes shared F&B core but declares no direct Commerce, Inventory, Finance, Customer or plugin API dependency. |

The package manifests currently report version `0.0.1`; Restaurant and
Kitchen set `publish_to: none`. Kitchen's description remains the generated
placeholder "A new Flutter package project." These are packaging/readiness
issues to address only after ownership and intended distribution are agreed.

## Public API evidence

### `ky_fnb_core`

Its public barrel exports both model types and Flutter widgets. The model
surface includes attention signals/queues, dietary tags, kitchen station and
pressure types, menu/category/item/availability/catalog types, recipe and
recipe ingredient/production types, service alerts, service context and status.
The same barrel also exports attention, metric, recipe-production and status
widgets.

**Finding:** F&B core currently mixes domain vocabulary with presentation
components. Keep the existing API compatible while assessing whether a
Flutter-free contracts package is truly needed. Do not create a new core
package merely to make the folder structure look cleaner.

### `ky_restaurant`

Its public barrel exports a broad workspace surface: controllers, immutable
snapshot/panel models, repository interface, route metadata, menu signal and
operational insight services, reservation and QR workflow types, and many
widgets. It also exports a demo snapshot.

The README documents host-managed workspace preference serialization,
callback-backed snapshot loading and host-adaptable route definitions.

**Finding:** this package is currently a restaurant operations/presentation
workspace, not a complete standalone restaurant backend or transaction engine.
Its large barrel needs API grouping and consumer analysis, not a blind package
split. Demo data must remain preview/test-only in production composition.

### `ky_kitchen`

Its public barrel re-exports shared F&B core models and widgets, exports
kitchen-specific ticket, queue, station board, action, handoff and screen
types, and also exports `models/order.dart`.

The README identifies the modular board API and explicitly says older
prototype screens remain at the package's top level during migration.

**Finding:** `models/order.dart` is a high-priority ownership check against
Commerce Order. Do not delete or rename it until its semantics, imports,
serialization and consumers are known. If it is a kitchen ticket/request
concept, rename only through an additive compatibility path; if it represents
a sale order, adapt it to canonical Commerce Order instead.

## Duplicate and integration candidates

| Candidate | Evidence | Next action | Safe disposition now |
|---|---|---|---|
| Legacy `modules/fnb/restaurant/` vs `ky_restaurant` | Both have restaurant-oriented repository/service/widget trees | Build exact import/export/consumer and behavior map | Audit; do not delete |
| `ky_kitchen/lib/` top-level prototypes vs `ky_kitchen/lib/src/` | Old screens, providers, models and newer modular API coexist; README acknowledges migration | Trace route/provider references and persisted formats | Freeze/migrate incrementally |
| Kitchen `models/order.dart` | Exported from the public barrel | Compare with Commerce Order and kitchen ticket contracts | Ownership unresolved |
| Menu and recipe aliases | Restaurant and Kitchen re-export/alias shared `ky_fnb_core` types | Verify there is exactly one implementation and no stale copies in legacy trees | Keep shared core as current canonical F&B API |
| F&B core widgets | Widgets and domain models share one package/barrel | Determine consumers and whether Flutter-free contracts improve reuse | Keep compatible; no premature extraction |
| `modules/coffee/` | Separate legacy coffee source tree | Compare brew/menu/recipe/production concepts with F&B core and Kitchen | Optional extension; do not make it a core dependency |

## Reuse map to validate against actual public APIs

| Need | Existing owner to inspect first | F&B responsibility |
|---|---|---|
| Sellable product, SKU, catalog and category | Commerce Product/Catalog | Menu presentation, service-specific availability and meal modifiers; reference canonical product IDs |
| Cart, checkout, sales order and cashier | Commerce Cart/Checkout/Order/POS | Restaurant service context and kitchen preparation request |
| Payment | Commerce Payment integration | Display/consume payment outcomes; no duplicate payment lifecycle |
| Ingredient stock, reservations and movements | Commerce Inventory | Recipe ingredient demand and explicit consumption/waste requests |
| Accounting, taxes and financial truth | Finance | Operational costing inputs and read-only food-cost/margin projections |
| Customer/person/organization identity | Customer and Identity | Reservation/contact context and scoped references |
| Staff identity and workforce lifecycle | Workforce | Station assignment and F&B-specific work instructions |
| Delivery, driver and fulfillment tracking | Logistics/Mobility capabilities | Food packaging/dispatch context and fulfillment integration |
| Printers, scanners, terminals and cash drawers | Hardware adapters | Optional print/scan/terminal contribution through host authorization |
| Shells, layouts, plugin lifecycle and UI primitives | Home/Admin/Workspace, Alhambra UI and plugin API/runtime/host | Feature contributions and host-injected ports; no new shell/manager |

This table is a reuse checklist, not a claim that each integration is already
implemented. The next audit must inspect the target owner's README, AGENTS,
manifest, public barrel, models, tests and plugin readiness before selecting
the integration contract.

## Priority findings

1. **The current packages are not integrated with Commerce at manifest level.**
   The package manifests only declare Flutter and shared F&B core. Integration
   therefore needs explicit host ports/adapters; do not add a direct
   dependency on a Commerce UI package simply to reach its data.
2. **Kitchen's exported `models/order.dart` requires immediate domain review.**
   The name is ambiguous and public. Establish whether it is a sale, kitchen
   ticket or legacy DTO before changing it.
3. **The shared core is Flutter-coupled.** It exports widgets as well as domain
   models. Decide whether a separate pure-Dart contract layer has measurable
   benefits and consumers before extraction.
4. **Restaurant's API surface is broad.** Reservation QR and workspace concerns
   may be logical sub-capabilities, but do not create packages for each folder.
5. **Legacy roots remain active-risk areas.** No deletion is safe until import,
   route, provider, generated-code, persistence and downstream app consumers
   are mapped.
6. **Plugin readiness is not established by these packages.** No manifest
   evidence here proves plugin registration, activation/deactivation, cleanup,
   host service injection or standalone product composition.

## Remaining M1 evidence gates

- Run `python3 scripts/architecture/source_dependency_graph.py` and its unit
  tests from a complete repository checkout; retain the generated report.
- Trace imports, exports, `part` directives and package dependencies across
  every F&B root and the relevant Commerce, Finance, Customer, Workforce,
  Logistics, Hardware, Home/Admin/Workspace and plugin packages.
- Trace route names, deep links, providers, dependency injection, plugin
  registration and host app consumers.
- Trace JSON codecs, generated serializers, local database keys, QR payloads,
  reservation/session preferences and all persisted formats.
- Inspect tests and fixtures for legacy behavior and migration contracts.
- Build a type-by-type disposition register: Keep, Canonicalize, Migrate,
  Forward, Freeze or Retire, with exact source paths and consumer evidence.
- Run formatter, analyzer, package tests and host composition tests in the
  real Flutter workspace; report actual Flutter/Dart versions and results.

## Commands and validation status

No local checkout or Dart/Flutter workspace was available in this GitHub API
audit. No formatter, analyzer, unit test, source dependency scanner, app build,
database migration or physical-device test is claimed as run. This document
records inspected GitHub manifests, public barrels, READMEs and directory
layout only.

## M1B — Source-level kitchen ownership findings

This pass inspected the current `main` source files and package README,
not only manifests and directory names. It narrows several earlier hypotheses
but does not complete the external consumer or persistence trace.

### Kitchen `Order` is a legacy sale-shaped model, not a preparation ticket

The public `ky_kitchen.dart` barrel exports `models/order.dart`. That model
contains `customerName`, `totalAmount`, `OrderStatus`, and line-level `price`.
Its `OrderItem` is keyed by `recipeId`. These are sale/order-shaped fields and
overlap the responsibility that the Commerce Order capability must own.

The newer `src/models/kitchen_ticket.dart` is a distinct preparation model:
it carries `orderId`, `stationId`, `dueAt`, a kitchen stage, and menu-item
references. The package README describes KitchenTicket and its action plan
as the kitchen execution API.

**Disposition:** treat the old exported `Order` / `OrderItem` types as legacy
compatibility surface, not the canonical sale model and not the preferred
kitchen workflow. New kitchen integrations must consume an accepted Commerce
order through a host adapter and create/use KitchenTicket for preparation.
Do not remove the legacy export or alter its serialized shape until every
consumer and persistence format is mapped. A later additive deprecation and
forwarding strategy must be tested before retirement.

### Other legacy kitchen roots are broader than kitchen execution

The current `ky_kitchen/lib` root still contains large prototype files for
customer, branch management/dashboard, menu, room layout, room reservation,
staff assignment and suppliers, alongside `models/` and `screens/`. These
names indicate candidate overlaps with Customer, Organization/Branch,
Commerce Menu/Catalog, Restaurant floor/reservation, Workforce and
Supply/Procurement capabilities. Filenames alone do not prove ownership or
active use.

**Disposition:** classify these as frozen legacy/prototype areas pending a
path-by-path import, route, provider, behavior and persistence trace. The
target modular Kitchen package should retain preparation tickets, stations,
pacing, firing, handoff and kitchen operator presentation. Move no code yet.

### Shared recipe and inventory model overlap

`ky_kitchen` publicly re-exports recipe and production types from
`ky_fnb_core`; its old `models/recipe.dart` and
`models/recipe_ingredient.dart` are additional legacy candidates. The old
`models/inventory_item.dart` is also a candidate duplicate of Inventory-owned
stock concepts. `models/staff.dart` is a candidate overlap with Workforce.
Their actual consumers and data contracts remain unverified.

**Disposition:** keep `ky_fnb_core` as the current F&B recipe contract owner,
keep Inventory authoritative for stock, and Workforce authoritative for staff
identity/lifecycle. Do not delete wrappers or legacy types before proving
consumer and persistence compatibility.

### Consumer-search limitation

GitHub code-search requests for selected package imports and symbols returned
zero matches with `incomplete_results: true`. This is not evidence that there
are no consumers. The complete recursive repository tree confirms the files
and package layout, but cannot replace a local source scan or AST-aware import
search.

### Revised M1B disposition register

| Source area | Evidence-backed direction | Current action |
|---|---|---|
| `ky_kitchen/src/models/kitchen_ticket.dart` and ticket workflow | Canonical kitchen preparation concepts | Keep and build new kitchen behavior here |
| `ky_kitchen/lib/models/order.dart` | Sale-shaped legacy API exported publicly | Freeze; compatibility only; do not use for new sale flows |
| `ky_kitchen/lib/models/recipe*.dart` | Overlaps shared F&B recipe exports | Freeze; migrate only with consumer/data evidence |
| `ky_kitchen/lib/models/inventory_item.dart` | Overlaps Inventory ownership | Freeze; use Inventory contracts for new stock behavior |
| `ky_kitchen/lib/models/staff.dart` | Potential Workforce identity duplication | Freeze; use Workforce references for new behavior |
| `ky_kitchen/lib/{customer,branch_*,menu,room_*,staff_assignment,supplier*}.dart` | Cross-domain legacy prototype surface | Freeze; map each file to canonical owner before moving |
| `ky_restaurant/lib/src/**` | Current modular restaurant workspace | Keep; continue extracting small internal components only when useful |
| `modules/fnb/restaurant/**` | Older overlapping restaurant feature root | Freeze; consumer and persistence trace required |

### Next safe implementation boundary

The next source milestone should introduce an explicit, host-injected adapter
from accepted Commerce order lines to kitchen preparation tickets. It must
preserve the Commerce order ID, line identity, quantities, modifiers and
dietary/allergen context; route to stations; carry tenant/workspace scope from
the trusted host; and be idempotent under retries. The adapter must not
import Commerce private implementation or make Kitchen own payment, pricing,
customer master data or inventory movements.

Before implementing it, inspect the actual Commerce Order public contracts,
F&B host/plugin interfaces and existing integration tests. The current audit
does not yet establish those concrete APIs, so no guessed adapter or
dependency has been added.

## Validation update

The source-level evidence above was read from GitHub `main` files and the
recursive repository tree. The GitHub code-search endpoint marked its results
incomplete. No local checkout, Dart AST scan, source dependency scanner,
formatter, analyzer, Flutter test, app build or runtime migration was executed.