# Commerce Plugin Boundaries and Consolidation

Status: **proposed migration contract**, based on a read-only repository audit
of `modules/commerce` on 2026-12-12.

## 1. Purpose and constraints

Convert the legacy commerce UI modules into independently composable Alhambra
plugins without turning Alhambra's neutral packages into a commerce application.

Alhambra remains the neutral host foundation:
- `alhambra_plugin_api` owns stable plugin and contribution contracts.
- `alhambra_plugin_runtime` owns plugin lifecycle and contribution cleanup.
- The deployable application owns compiled plugin instances and bundle selection.
- Commerce plugins live in the product/extension layer and depend on the narrow
  Alhambra public API, not on host internals.

The current runtime is compiled composition of trusted Dart implementations.
It is not arbitrary downloaded-code execution and does not provide a sandbox.
Capability negotiation is compatibility checking, not authorization.

## 2. Target ownership matrix

| Capability | Owns | Depends on (contracts only) | Must not own |
|---|---|---|---|
| Commerce foundation | Stable commerce IDs, channel context, shared presentation DTOs and plugin composition conventions | Alhambra Plugin API; host-provided identity/tenant context | Product aggregates, ledger, inventory database |
| Product | Product identity, SKU/variants/specifications/categories and product management UI | Identity/Organization, Document, Media, Supply Chain availability as needed | Stock ledger, accounting, customer master |
| Catalog | Published catalog, assortment/query/filter and storefront catalog UI | Product, Pricing, Channel | Product master persistence |
| Pricing | Price lists, quote/display price and price resolution UI | Product IDs, Currency/Money contract from owning finance/shared contract | Ledger postings, wallet balances |
| Promotion | Campaigns, discounts, coupon eligibility and redemption presentation | Pricing, Customer, Order context | Payment settlement/accounting |
| Cart | Cart identity, lines, quantities and cart presentation | Product, Pricing, Customer/Identity context | Order persistence, payment |
| Order | Commercial order lifecycle and order workspace | Cart snapshot, Customer reference, Pricing quote, Fulfillment and Payment status contracts | Stock mutation, payment execution, ledger |
| Checkout | Checkout orchestration and user journey | Cart, Order, Payment, Fulfillment, Customer | Payment provider credentials or fulfillment execution |
| Payment UI adapter | Payment method selection and provider handoff presentation | Payment capability contract | Payment ledger, settlement, stored secrets |
| POS | Counter/terminal experience and POS-specific composition | Product, Catalog, Cart, Checkout, Order, Payment, Inventory availability, Identity | Duplicate product/order/payment/stock domain models |
| Marketplace | Seller/listing/buyer marketplace journeys | Product, Catalog, Order, Customer, Payment, Fulfillment | Seller identity or finance ledger |
| Omnichannel | Cross-channel activity and channel context | Contributions/events from Order, POS, Marketplace, Catalog | Owning each channel's source data |
| Subscription | Subscription purchase and customer-facing lifecycle | Product/Offering, Pricing, Order, Payment | Billing ledger and payment processing |
| Affiliate | Referral and attribution presentation | Customer/Identity, Order, Finance commission contract | Commission ledger |
| Inventory (currently nested here) | Stock, warehouse, purchase order, stock count, replenishment | Product IDs, Supply Chain contracts | Commerce plugin bundle as a mandatory dependency |
| POS hardware | Device discovery/configuration and peripheral adapters | POS extension points, platform APIs | POS order/payment domain state |
| Commerce workspace/dashboard | Optional cross-capability workspace, setup and operational views | Capability status/read models | Canonical business records |

The matrix deliberately distinguishes Product from Catalog, Order from
Checkout, and Payment UI from payment execution. These are separate ownership
boundaries, not reasons to duplicate domain models.

## 3. Audit findings

The existing tree has 1,618 files below `modules/commerce`. It is a legacy
application module tree rather than a set of independent Dart packages:
- Product and Inventory import each other's models/routes.
- Checkout directly imports POS channel/customer/order types and mutates the
  ecommerce order provider and cart provider.
- Catalog providers read the legacy Product Riverpod provider.
- POS contains its own cashier/order/payment/stock behavior models.
- Order includes cart item and POS-oriented screens/models.
- Most modules use the legacy `ky_core` feature route contract, not
  `AlhambraPlugin` / `PluginContext`.
- `ky_cashier` is a nested standalone Flutter application and should not be
  treated as an Alhambra plugin merely because it is below this directory.

### Exact duplicate-content register

These pairs/triples had identical Git blob content at audit time:

| Duplicate paths | Required consolidation |
|---|---|
| `catalog/states/catalog_provider.dart` and `catalog/states/ecommerce_catalog_provider.dart` | Keep one canonical implementation; retain the old import path temporarily as a re-export. |
| `checkout/states/checkout_provider.dart` and `checkout/states/ecommerce_checkout_provider.dart` | Keep one canonical implementation; retain compatibility re-export. |
| `checkout/widgets/checkout_panel.dart` and `checkout/widgets/ecommerce_checkout_panel.dart` | Keep one canonical implementation; retain compatibility re-export. |
| `hardware/cash_drawer/screens/cash_setting_screen.dart` and `hardware/cashdrawer/screens/cashdrawer_setting_screen.dart` | Choose one canonical path after import/route audit; retain a deprecated forwarding export if public imports exist. |
| `point_of_sales/order/models/status`, `point_of_sales/payment/models/status`, `point_of_sales/promotion/models/status` | Inspect file type/content and consumers; replace repeated generic status model with a typed shared status contract only if semantics are identical. |

Do not delete compatibility paths in the first consolidation commit. First
search all imports, exports, route registrations, generated files and tests.
A duplicate blob is evidence of duplicated content, not proof that every
consumer can be moved without a compatibility period.

## 4. Plugin boundary

Each independently selectable capability MUST expose:
- stable reverse-DNS plugin ID (for example `andalus.commerce.catalog`);
- semantic plugin version and documented host/API compatibility;
- declared required and optional capability IDs;
- explicit navigation/view/command/settings contributions registered during
  `activate`;
- owner-scoped contribution cleanup and idempotent resource disposal;
- no hidden global service locator or direct dependency on the host router;
- deterministic tests for activation, duplicate activation, partial failure,
  deactivation and contribution cleanup.

A commerce plugin SHOULD expose a small adapter interface that maps existing
module screens into Alhambra contribution builders. Its public contract must
not expose Riverpod providers, GoRouter objects, `ky_core`'s `FeatureRoutes`,
database entities or product backend repositories.

A plugin pack MAY compose several plugins (for example POS = Catalog + Cart +
Checkout + Order + Payment UI + optional Inventory availability + optional
hardware). The pack is a host-owned compile-time list, not a new shared domain
aggregate. Optional capabilities must remain optional and a missing optional
provider must degrade gracefully.

## 5. Versioned capability namespace

Proposed IDs (version ranges are resolved by the host's capability negotiation):

- `commerce.product`
- `commerce.catalog`
- `commerce.pricing`
- `commerce.promotion`
- `commerce.cart`
- `commerce.order`
- `commerce.checkout`
- `commerce.payment-ui`
- `commerce.pos`
- `commerce.marketplace`
- `commerce.omnichannel`
- `commerce.subscription`
- `commerce.affiliate`
- `commerce.inventory-availability` (consumer contract only; implementation
  belongs to Supply Chain)
- `commerce.pos-hardware`

Do not use UI visibility, installed status or capability negotiation as an
authorization decision. The owning backend authorizes each protected action.

## 6. Extraction sequence

### M1 — Baseline (this change)
- Record current inventory and ownership.
- Establish duplicate register and no-delete-before-reference-audit rule.
- Document plugin boundary and capability namespace.

### M2 — Contract seam
- Define immutable, versioned presentation/command DTOs and capability IDs.
- Add host-injected ports for product lookup, price quote, cart persistence,
  checkout, order query, payment handoff and fulfillment selection.
- Add contract tests; no backend persistence or new domain source of truth.

### M3 — First compiled plugin slice
- Extract Catalog read UI and Product read presentation as a host-composed
  plugin package/example.
- Keep Product write workflows in their owning capability and route writes
  through injected commands.
- Prove the plugin can be activated and deactivated without importing
  `ky_core` or mutating global router state.

### M4 — Cart, Checkout and Order
- Make Cart the only owner of cart line state.
- Make Checkout orchestrate ports; it must not instantiate POS domain models.
- Make Order the only owner of commercial order presentation/lifecycle DTOs.
- Payment and Fulfillment remain external ports.

### M5 — POS and Omnichannel
- Compose POS from the capabilities it needs.
- POS may provide terminal-specific behavior and contribution adapters, but
  not duplicate Product, Cart, Order, Payment or Inventory sources of truth.
- Omnichannel aggregates events/contributions rather than re-owning channel data.

### M6 — Inventory and hardware separation
- Move Inventory implementation ownership to the Supply Chain extension.
- Retain a narrow availability/stock-read contract for Commerce/POS.
- Keep hardware integration optional and independently replaceable.
- Evaluate `ky_cashier` separately; do not silently merge its database or models.

### M7 — Cleanup and release
- Remove deprecated duplicate paths only after repository-wide reference checks.
- Add plugin conformance, compatibility, package API and host composition CI.
- Publish an example host bundle and migration guide.

## 7. Acceptance gates

A capability is ready to be called an Alhambra plugin only when:
1. It compiles against the supported Alhambra Plugin API/SDK without importing
   `ky_core` or the standalone `alhambra/` application.
2. It has a stable plugin ID, semantic version and capability requirements.
3. All host surfaces are contributed through `PluginContext`.
4. Its dependencies are injected; no hidden provider/repository globals.
5. It cleans up all owned contributions/resources after deactivation.
6. It does not duplicate another capability's domain state.
7. It has unit, plugin conformance and host composition tests.
8. Its compatibility and failure behavior are documented.

## 8. Non-goals

- No dynamic execution of downloaded Dart code.
- No authorization by capability declaration or UI visibility.
- No new accounting, inventory, identity, customer or payment source of truth.
- No mass file moves/deletions before consumer and route compatibility audits.
- No requirement that every host install every commerce capability.
