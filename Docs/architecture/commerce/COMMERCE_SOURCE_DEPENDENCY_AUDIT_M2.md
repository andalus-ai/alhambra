# Commerce source and dependency audit M2

Status: **repository-tree and targeted source audit completed; full checkout-generated consumer graph pending**  
Baseline: `main` at `1456d0de635171f28bea231cb1b1b9eb83f003a1`  
Scope: `modules/commerce/**`, `modules/hardware/**`, relevant POS, Payment, Finance and Supply Chain packages.

## 1. Executive result

M2 confirms that Commerce is a large legacy application source tree, not a collection of independently installable capability packages. Its largest ownership risks are legacy Inventory, mixed Product/stock responsibilities, POS application coupling and two parallel Hardware source trees.

This milestone records repository-tree evidence and targeted source inspection. It does **not** claim a complete import/export, route, provider, generated-code or persisted-data dependency graph: no local checkout or generated architecture-audit artifacts were available in this session. No production sources are moved or deleted by this milestone.

## 2. Tracked source inventory

The recursive Git tree at the baseline contains 1,595 blob entries under `modules/commerce/` and 35 under `modules/hardware/`. Counts include source, tests and documentation where present; they are not Dart-only counts or implementation-completeness measures.

| Commerce subtree | Tracked files | Assessment |
|---|---:|---|
| `inventory/` | 626 | Largest legacy area; migration consumer, not canonical stock authority |
| `product/` | 319 | Product master mixed with stock, pricing and availability concerns |
| `point_of_sales/` | 299 | Large application composition; not a package |
| `order/` | 124 | Commercial order UI/lifecycle plus integration concerns |
| `dashboard/` | 120 | Optional workspace and presentation composition |
| `hardware/` | 24 | Parallel legacy device-facing source |
| `checkout/` | 11 | Checkout workflow/presentation |
| `cart/` | 5 | Cart presentation/state |
| `catalog/` | 3 | Catalog legacy provider source and docs |
| `channel/` | 2 | Sales channel models/presentation |
| `reports/` | 4 | Reporting presentation/service source |

The listed subtrees do not sum to the entire Commerce tree; additional areas include promotion, ecommerce, customer, terminal and other sources. No `pubspec.yaml` was found under `modules/commerce/**` in the recursive tree. This confirms the family is currently source-only and does not prove its sources are unused.

## 3. Exact duplicate evidence

Git blob SHA comparison identifies **23 exact-content duplicate groups** between `modules/commerce/hardware/**` and `modules/hardware/**`. They cover:

- Barcode scanner screens and widgets.
- Cash drawer settings, provider and model sources.
- Keyboard screen and shortcut state/utility.
- Printer settings screens, service and provider.
- Receipt models and template utilities.
- Scanner settings, screen, service, provider and widget.

There are also **three exact-content duplicate groups within Commerce itself** (seven paths total):
- `checkout/widgets/checkout_panel.dart` and `ecommerce_checkout_panel.dart`.
- The two cash drawer setting screens under `hardware/cash_drawer` and `hardware/cashdrawer`.
- The extensionless `status` source repeated under POS order, payment and promotion models.

Blob identity is evidence of identical content only. It does not prove equivalent relative import resolution, route identity, runtime registration, persistence keys or safe deletion. In particular, the two Hardware trees have different relative dependency roots. Keep compatibility paths until a checkout-generated consumer trace and regression tests establish a safe migration.

## 4. Targeted source findings

### 4.1 Catalog and Product

- `modules/commerce/catalog/README.md` records that the legacy catalog providers read the legacy Product Riverpod provider and filter loaded records in memory.
- `Docs/architecture/commerce/COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md` records the provider duplication and explains why the legacy Product provider is not a production tenant/workspace-scoped query port.
- `modules/commerce/product/states/product_provider.dart` imports Kaysir-owned product state and static REST services. It also exposes stock mutation behavior.
- `modules/commerce/product/services/inventory_service.dart` returns hard-coded demonstration product/stock data.
- `modules/commerce/product/services/product_database.dart` is currently only an empty `DatabaseService` declaration.

Decision:
- Keep Product master ownership distinct from Catalog publication/query.
- Keep the current Product source as a legacy migration source until a verified Product service and consumer map exist.
- Do not connect a production Catalog plugin directly to the legacy global Product provider.
- Separate price and stock read models from Product master; do not infer that this means a new package is ready to be created.

### 4.2 Inventory and Supply Chain

- `modules/commerce/inventory/states/inventory_item_provider.dart` seeds hard-coded in-memory records and provides synchronous state mutation.
- `modules/commerce/inventory/services/inventory_stock_mutation_service.dart` builds item, quantity and movement changes.
- `modules/commerce/inventory/services/inventory_stock_mutation_application_service.dart` applies three independent callbacks sequentially. This is not a transaction and has no rollback, revision fencing or durable outbox guarantee.
- `Docs/architecture/supply_chain/SUPPLY_CHAIN_INVENTORY_BACKEND_READINESS_M19.md` explicitly classifies the legacy state as demo/presentation-oriented and identifies `packages/alhambra_supply_chain_inventory_domain` as the canonical domain contract owner.

Decision:
- Freeze new authoritative stock behavior in Commerce Inventory.
- Keep its screens as migration consumers/projections.
- Integrate with Supply Chain through verified application contracts and host-injected trusted ports.
- Never dual-write legacy and canonical stock stores.
- Do not move the legacy mutation services verbatim into a new package.

### 4.3 POS

- `modules/commerce/point_of_sales/README.md` classifies POS as a legacy application module, not an installable package.
- `Docs/architecture/commerce/COMMERCE_POS_PACKAGE_EXTRACTION_MAP_M15.md` records the earlier 286-Dart-file POS inventory and identifies cashier/order integration coupling.
- The POS subtree still composes Product, Customer, Terminal, Payment, Promotion, Commerce API and legacy services.
- Existing package boundaries include `alhambra_commerce_pos_domain`, `alhambra_commerce_pos_storage`, `alhambra_commerce_pos_bootstrap`, `alhambra_commerce_pos_crypto` and `alhambra_commerce_pos_sembast`.
- `modules/commerce/point_of_sales/AGENTS.md` requires domain/UI separation, forwarding exports during migration, persisted-payload compatibility and host-injected durable storage/key management.

Decision:
- Reuse these packages; do not create a second POS domain or outbox.
- Treat cashier as a composition layer, not a domain owner.
- Preserve payload, outbox, idempotency and offline compatibility during future slices.
- Keep concrete persistence/encryption guarantees at the selected adapter/host boundary.

### 4.4 Hardware

- `modules/hardware/README.md` and `Docs/architecture/hardware/HARDWARE_MODULE_CONSOLIDATION_M1B.md` already establish that both Hardware trees are legacy source trees and must not be merged solely because paths or file contents match.
- `Docs/architecture/hardware/HARDWARE_SOURCE_TRACE_M1C.md` records the earlier 25-pair source inventory and the missing generated source-graph evidence at that time.
- The current tree still contains parallel device source paths; `ScannerService` in the Commerce tree is a stream-controller stub with no real device implementation.
- `examples/commerce_pos_hardware_plugin` remains the host-injected, vendor-neutral port reference; it is not a production driver bundle.
- `modules/hardware/ky_print_recipe` is a nested package whose documented API is a calculator starter, not a receipt-printer SDK.

Decision:
- Do not bulk-delete one tree or promote legacy Riverpod providers to generic Hardware.
- Separate device-neutral contracts, POS-specific settings/UX and optional platform/vendor adapters.
- Use host-injected device ports; preserve authorization and audit for cash-drawer operations and idempotency for print jobs.

### 4.5 Finance and Payment

- `modules/payment` is the provider-neutral Payment capability family; provider execution and payment lifecycle remain Payment-owned.
- `modules/finance/ky_money` owns exact Money semantics; Finance owns accounting, billing, cash management and financial records.
- POS may present tender/cashier workflows and orchestrate these capabilities, but it must not create duplicate payment execution, Money or accounting records.

## 5. Package and composition evidence

The repository tree contains the following relevant manifests:

- POS: five packages under `packages/alhambra_commerce_pos_*`.
- Supply Chain Inventory: domain, application and SQLite packages under `packages/alhambra_supply_chain_inventory_*`.
- Payment: provider-neutral core/UI and optional Stripe Flutter adapter under `modules/payment`.
- Hardware: nested `modules/hardware/ky_print_recipe`, not a general device plugin SDK.
- Examples: Commerce Catalog, Ordering, POS plugin, POS mobile host and optional POS Hardware plugin/mobile adapter.

There are no package manifests inside `modules/commerce/**` at the audited baseline. Existing package manifests and examples do not prove all runtime integrations are production-ready; inspect their README, tests, host composition and adapter guarantees before adoption.

## 6. Dependency graph status and remaining evidence

| Evidence | Status |
|---|---|
| Recursive repository tree and tracked path inventory | Completed |
| Blob SHA exact-duplicate comparison | Completed |
| Targeted Product, Catalog, Inventory, POS and Hardware source inspection | Completed |
| Existing package and architecture-document reconciliation | Completed |
| Complete import/export and transitive import graph | Pending checkout-generated scanner output |
| Route/deep-link registrations and consumers | Pending |
| Riverpod/provider registration and consumers | Pending |
| Generated source and build-runner references | Pending |
| Persisted settings keys, schemas and serialized payload consumers | Pending |
| Downstream app/repository consumer compatibility | Pending |
| Flutter analyzer, formatter and tests | Not run in this remote audit |

GitHub code search did not provide a usable complete consumer graph in this audit; absence of search results is not evidence of no references. Run the repository's architecture discovery/audit scripts in a checkout and attach their JSON/Markdown artifacts before authorizing file moves.

## 7. Safe migration ledger

| Source area | M2 decision | Next action |
|---|---|---|
| Catalog | Legacy query/presentation source | M3: retain one provider implementation after local reference/route proof; use the compiled plugin reader port |
| Product | Legacy mixed owner | M3: map models, API calls, stock and pricing fields to canonical contracts; do not extract blindly |
| Inventory | Migration consumer | M4: build Supply Chain-backed projections and host service integration; retire legacy mutations only after parity tests |
| POS | Optional composition | M5: continue existing POS package extraction in dependency order |
| Hardware | Two compatibility source trees | M6: migrate callers to host-injected ports; keep old import paths during transition |
| Order/Checkout/Cart | Commercial workflows | After M3, audit boundaries and extract one independently testable vertical slice |
| Dashboard/Reports | Optional presentation/read models | Keep out of mandatory Commerce runtime; use capability-owned facts and Finance reports where applicable |

## 8. Acceptance gates before any deletion or move

A candidate source can be moved or removed only when all applicable checks pass:

1. Search every direct and transitive import/export/part reference from a full repository checkout.
2. Trace route IDs, deep links, feature registrations, provider overrides and app composition.
3. Trace generated files and code-generation inputs.
4. Identify persisted keys, serialized field names, migrations, offline snapshots and outbox payload versions.
5. Identify consumers in examples, tests, apps and other repositories where known.
6. Provide a canonical replacement with public exports and compatibility forwarding where needed.
7. Run formatter, analyzer, focused package tests, host composition tests and persistence/serialization regression tests.
8. Update module catalog, package ownership inventory, capability relationship graph and docs in the same migration change.

## 9. M3 recommendation

Start with the smallest safe commercial slice: **Catalog provider consolidation and Product read-contract boundary**.

The M3 change should:
- Inspect the exact local provider references and routes.
- Confirm which provider file is canonical and preserve any required old import/export path.
- Keep Catalog query/presentation separate from Product master.
- Keep the compiled Catalog plugin dependent only on its host-injected reader contract.
- Add focused provider and route compatibility tests.
- Avoid creating a Product package until Product identity, pricing, inventory and tenant-scoped query ownership are separately resolved.

No Inventory, Hardware or POS source should be physically moved as part of M3.
