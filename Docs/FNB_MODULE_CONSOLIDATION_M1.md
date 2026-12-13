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
