# Commerce ownership and consolidation M1

Status: **ownership baseline and staged migration plan**  
Repository: `andalus-ai/alhambra`  
Baseline: 2026-12-28

## Purpose

Consolidate the legacy `modules/commerce/` tree with the canonical capabilities already present across Alhambra. This document establishes ownership and safe migration order; it does not authorize bulk file moves or claim that legacy screens are independently installable plugins.

Alhambra remains a neutral, reusable foundation. Commerce is an optional family of commercial capabilities. Products select the smallest required capabilities and compose them through public APIs and host-injected ports.

## Architectural rule

**Commerce owns commercial intent and workflows; it does not own every capability involved in completing a sale.**

A sale may compose Product, Catalog, Cart, Checkout, Order, Promotion, Payment, Finance, Inventory, Fulfillment, Customer/CRM, Hardware, Workforce and other optional capabilities. Composition does not transfer domain ownership.

## Target ownership matrix

| Capability / concern | Canonical owner | Commerce responsibility | Explicit non-ownership |
|---|---|---|---|
| Product master, variants, attributes, product lifecycle | Product capability (legacy source currently under `modules/commerce/product`; package boundary/readiness must be verified) | Consume product contracts; provide commerce-specific selection/presentation | Do not create POS-local product or stock masters |
| Catalog and assortment | Commerce Catalog | Published assortment, browse/query/filter presentation and channel-specific catalog composition | Product master data and inventory availability authority |
| Cart | Commerce Cart | Cart lines, quantities, cart lifecycle and pricing inputs/read models | Money primitives, authoritative inventory reservation and payment |
| Pricing | Commerce pricing capability or existing owner after source audit | Commercial price-list/price-quote orchestration and presentation | Ledger, tax accounting, FX or provider settlement |
| Promotion / discount | Commerce Promotion | Promotion definitions/selection and commercial eligibility contracts where owned | Payment execution and accounting postings |
| Checkout | Commerce Checkout | Orchestrate quote validation, delivery/fulfillment choice, payment intent handoff and order submission | Payment execution, inventory reservation authority, fulfillment execution |
| Order | Commerce Order | Commercial order lifecycle, amendments and order read models | Payment transaction ledger, stock ledger and shipment execution |
| Returns / refunds | Commerce owns return intent and commercial case; Payment/Finance own execution and accounting effects | Coordinate return workflow and request refund/adjustment through contracts | Do not implement a second payment refund engine or financial ledger |
| Sales channel / omnichannel | Commerce Channel / Omnichannel | Channel identity, channel context and cross-channel experience | Provider credentials, customer master and domain records owned elsewhere |
| POS / cashier | Commerce POS composition | Terminal workflow, cashier interaction, sale launch, shift/session UX and composition of shared capabilities | Product, Order, Payment, Inventory, Finance, Customer and device-driver ownership |
| Payment methods and payment execution | `modules/payment` | Request payment, consume status and render commerce context | Provider integrations, authorization, capture, refund execution and authoritative payment state |
| Money / currency primitives | Finance shared primitive owner (`modules/finance/ky_money`) | Consume exact-money types and formatting contracts | No Commerce-local Money or currency arithmetic model |
| Cash management / cash sessions | Finance cash capability, with POS-specific session UX in POS | POS cash drawer workflow and tender handoff through Finance/Payment contracts | Accounting ledger and cash reconciliation duplication |
| Accounting, receivables, billing, treasury, tax and financial reporting | Finance capabilities | Emit/consume commercial facts and financial read models through contracts | Journal posting, invoice ledger, settlement and accounting policy |
| Inventory, stock, lots, warehouse, procurement and replenishment | Supply Chain Inventory / related supply-chain capabilities | Read availability; request reservations/fulfillment through owned contracts | Stock records, stock mutations, valuation authority and warehouse policy |
| Fulfillment / delivery | Supply Chain or dedicated Fulfillment capability, subject to catalog evidence | Select options and coordinate fulfillment intent | Dispatch, shipment and warehouse execution |
| Scanner, printer, cash drawer, scale and terminal peripherals | Hardware contracts and optional device/platform adapters | POS consumes optional host-injected device ports | Device discovery, vendor SDKs, transport, platform permissions and generic device lifecycle |
| Customer and loyalty identity/profile | CRM / Customer and dedicated loyalty capability where registered | Consume customer context and loyalty decisions | Customer master, identity, consent and authorization |
| Workforce / cashier identity and approvals | Workforce / Identity / Security owners | Display host-authorized operator context | Authentication, role grants, approvals and authorization policy |
| Reporting and analytics | Reporting/analytics owner or capability-specific read models | Provide commerce metrics and reports from owned facts | Reimplement source-of-truth records or accounting reports |

Where a named capability does not yet have a verified package/public contract, keep the legacy source classified as a migration source or candidate. Do not invent a new package merely to make the table look complete.

## Target composition

```text
Neutral Alhambra foundation
  core / plugin API + runtime / UI / data / network / localization
                         |
             optional capability packages
                         |
  Product + Catalog + Cart + Pricing + Promotion
                         |
              Checkout + Order
                         |
       +-----------------+-------------------+
       |                 |                   |
     Payment           Finance        Supply Chain
       |                 |                   |
  provider adapters   accounting/cash   inventory/fulfillment
       |
  optional Hardware contracts + device adapters

POS = terminal/cashier composition over the selected capabilities
Retail / E-commerce / F&B / Distribution = separate vertical compositions
```

Dependency direction must remain acyclic. Shared capabilities expose public contracts; adapters implement ports; the host supplies trusted identity/tenant scope, authorization, persistence, routing, localization and concrete integrations. UI visibility and client-provided identifiers are never authorization.

## Existing source-to-owner disposition

| Legacy path | Disposition |
|---|---|
| `modules/commerce/product` | Keep as the current Product migration source until the canonical Product package/API and all consumers are proven. Extract/reuse one Product owner; do not duplicate in POS. |
| `modules/commerce/catalog` | Retain as Catalog presentation/legacy source; align to the canonical Catalog capability and remove duplicate providers only after reference tracing. |
| `modules/commerce/cart` | Retain as Cart presentation/state migration source; move authoritative behavior to a pure capability only where a verified backend/contract exists. |
| `modules/commerce/checkout` | Keep orchestration-only; depend on Cart, Order, Payment and Fulfillment ports. Remove duplicated providers/panels after compatibility tests. |
| `modules/commerce/order` | Retain Order UI/read-model source; preserve persisted payload and POS outbox contracts. |
| `modules/commerce/channel`, `omni_channel` | Consolidate channel identity and omnichannel composition; do not create duplicate provider/customer records. |
| `modules/commerce/point_of_sales` | Keep as POS composition and migration source. Reuse the existing `alhambra_commerce_pos_*` packages; do not create a second POS domain. |
| `modules/commerce/inventory` | Freeze new domain behavior. Migrate consumers to `alhambra_supply_chain_inventory_*` public APIs; retain only compatibility projections until traced and tested. Never dual-write. |
| `modules/commerce/hardware` | Freeze new device implementations. Reconcile with `modules/hardware` and the existing host-injected hardware example; preserve both import paths until consumer and settings compatibility are proven. |
| `modules/commerce/reports` | Keep presentation/query contribution only; use Finance/Commerce/Inventory-owned facts and canonical reporting contracts. |
| `modules/commerce/dashboard` | Treat as optional workspace/setup composition, not a required Commerce runtime dependency or global shell. |
| `modules/commerce/payment_button.dart` | Replace direct behavior with a thin Payment capability UI contribution or compatibility adapter; no provider execution in the widget. |
| `modules/commerce/ky_cashier` | Legacy standalone application; audit separately, do not bundle or treat as a plugin. |

## Reuse decisions already established

- POS domain/outbox state and codec: `packages/alhambra_commerce_pos_domain`.
- POS storage port: `packages/alhambra_commerce_pos_storage`; concrete storage adapters remain optional and require explicit security/durability evidence.
- POS bootstrap, crypto and Sembast experiments: retain their current package boundaries and readiness caveats; package existence is not production approval.
- Supply Chain Inventory domain/application: `packages/alhambra_supply_chain_inventory_domain` and `packages/alhambra_supply_chain_inventory_application`; legacy Commerce inventory providers are not authoritative.
- Payment: `modules/payment` and its provider-neutral core/adapters.
- Finance Money: `modules/finance/ky_money`; Finance accounting/cash/billing remain Finance-owned.
- Hardware: use the host-injected ports in `examples/commerce_pos_hardware_plugin` as the current architectural reference, not as a production driver.
- Alhambra plugin API/runtime and `packages/alhambra_ui` remain the framework and design-system owners.

## Migration sequence

### M1 — ownership and inventory baseline
- Register this ownership matrix and link it from the Commerce family, module catalog and documentation index.
- Reconcile broken/stale references to historical commerce and hardware audit documents.
- Record exact package and source-only module ownership without changing production imports.

### M2 — source and consumer evidence
- Run checkout-backed import/export, route/deep-link, provider, generated-source, persisted-key/schema and test reference searches.
- Build an ownership ledger for every legacy folder and every overlapping hardware path.
- Compare exact duplicate blobs separately from semantic duplication; preserve relative-import behavior.
- Inspect package manifests, public barrels and tests for Product, POS, Inventory, Payment and Hardware before selecting extraction targets.

### M3 — remove duplicate implementations safely
- Consolidate exact duplicate providers/widgets only after identifying the canonical implementation.
- Preserve deprecated forwarding exports and route aliases where required.
- Do not delete source based on path similarity, file hashes or lack of GitHub code-search results.

### M4 — capability integration
- Migrate Catalog/Product/Cart/Checkout/Order consumers one vertical slice at a time to verified public APIs.
- Keep Checkout as orchestration; require trusted host authorization and backend service readiness.
- Integrate POS as a consumer/composition of shared capabilities.
- Migrate Inventory to Supply Chain contracts and Hardware to optional injected ports/adapters.

### M5 — host and product profiles
- Prove Commerce-only, POS-only, E-commerce, Retail and F&B compositions can select capabilities independently.
- Prove no-hardware and no-finance profiles work where the selected workflow does not require them.
- Add plugin lifecycle, activation rollback, deactivation, compatibility and host-composition tests.

### M6 — retire legacy paths
- Remove legacy source only after all imports, exports, routes, persisted formats, generated files and consumers are migrated and tests prove compatibility.
- Update package inventory, source-only catalog, relationship graph, docs navigation and migration evidence in the same change.

## Required audit and verification evidence

A complete source move cannot be performed safely from the remote directory listing alone. The current checkout must be used to run:

- `rg` searches for every import/export/part reference, route identity, provider registration, generated file and persisted key.
- `python scripts/architecture/discover_capabilities.py --search <term>` for each candidate owner.
- `python scripts/architecture/audit_package_dependencies.py` and the package catalog/relationship validators after registry changes.
- Focused formatter, analyzer and tests in every changed package, plus plugin conformance and host composition tests where applicable.

Do not claim that legacy imports, routes, persisted settings or runtime behavior are migrated until those checks actually run. Do not bulk-move or delete files without checkout-backed evidence.

## Acceptance criteria

- One canonical owner for each business concept and source-of-truth record.
- Commerce contains commercial capabilities and compositions, not duplicate Finance, Payment, Inventory, Customer or Hardware engines.
- POS is optional and composes shared capabilities.
- Hardware and provider adapters are optional and host-selected.
- Dependency graph is acyclic; package/module registries and relationship graph are accurate.
- Existing public APIs, route identities and persisted data remain compatible until an explicit migration is verified.
- Tests prove both selected-capability and omitted-capability host compositions.
