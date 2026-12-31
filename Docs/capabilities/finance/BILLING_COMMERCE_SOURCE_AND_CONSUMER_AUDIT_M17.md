# Billing Commerce Source and Consumer Audit — M17

**Status:** Targeted source-backed audit of the legacy Billing catalogue/cart/checkout slice. No production source, route, provider, package dependency, serialized format or runtime behavior is moved or deleted.
**Audited revision:** `a994f460e0a09508c984bbc520dff39e392d1ab7`.

## Decision

Do not extract the legacy Billing `Product`, `CartItem`, demo catalogue repository or demo checkout repository into a new Commerce package. Commerce already owns product, cart, order and checkout surfaces. The legacy Billing slice is a self-contained demonstration flow whose data and receipt semantics are not compatible with Commerce's operational product/order/checkout contracts.

Do not directly replace the Billing checkout provider with the existing Commerce checkout provider. The two workflows mean different things:
- Legacy Billing checkout composes cart rows into invoice line items, applies a Billing business-domain profile's tax mode and returns an in-memory Billing receipt.
- Commerce checkout validates sales channel, payment selection, customer and fulfillment requirements, then completes a Commerce order and clears its cart.

A safe integration is a future, explicit billable-source adapter: Commerce supplies an approved source reference and immutable commercial/pricing snapshot; Billing creates and issues an invoice against that source. It must not silently turn a Commerce cart checkout into an invoice or treat a demo receipt as an order.

## Evidence inspected

The audit used the recursive repository tree at the audited revision and fetched these exact source files:

### Legacy Billing slice

- `modules/finance/ky_billing/lib/billing/models/billing_product.dart`
- `models/billing_cart_item.dart`
- `models/billing_checkout.dart`
- `repositories/billing_product_catalog_repository.dart`
- `repositories/billing_checkout_repository.dart`
- `states/billing_product_catalog_provider.dart`
- `states/billing_cart_provider.dart`
- `states/billing_checkout_provider.dart`
- `widgets/billing_product_grid.dart`
- `widgets/billing_checkout_dialog.dart`
- `billing_routes.dart`
- `billing_features.dart`
- `utils/billing_cart_invoice_line_items.dart`
- `widgets/billing_product_card.dart`
- `widgets/billing_cart_panel.dart`
- `billing/billing.dart` (internal legacy barrel)
- `modules/finance/ky_billing/pubspec.yaml`

### Existing Commerce surfaces

- `modules/commerce/product/models/product.dart`
- `modules/commerce/product/product_routes.dart`
- `modules/commerce/product/models/product_pricing_management.dart`
- `modules/commerce/cart/states/cart_providers.dart`
- `modules/commerce/order/cart_item.dart`
- `modules/commerce/checkout/models/checkout_session.dart`
- `modules/commerce/checkout/models/fulfillment.dart`
- `modules/commerce/checkout/states/checkout_provider.dart`
- `examples/commerce_catalog_plugin/lib/src/commerce_catalog_product.dart`

The Finance capability index already states Commerce owns catalog, cart, checkout and order workflows, while Finance owns accounting treatment. The example Commerce catalog plugin defines a host-projected read model and explicitly leaves Product domain and persistence to the host.

## Source-level findings

### Legacy Billing product catalogue

- `Product` is a tiny local DTO: `id`, `name`, `double price`, free-text `category` and optional `imageUrl`. It is not the Commerce Product aggregate and has no SKU, variant, availability, sales-channel or inventory contract.
- `BillingProductCatalogRepository` exposes only `fetchProducts(tenantId)`.
- Its only supplied implementation is `DemoBillingProductCatalogRepository`, which delays and returns five hard-coded products. It does not read authoritative product data or enforce tenant-scoped authorization.
- `BillingProductCatalogProvider` defaults to the demo repository and exposes filters/categories over that demo list.
- The UI grid and card render this data as a product workspace inside Billing routes.

### Legacy Billing cart

- `CartItem` stores the legacy Billing Product, quantity and `tenantId`; its total is binary floating-point multiplication.
- `CartNotifier` is process-local Riverpod state. It groups by product ID plus tenant ID, and exposes global and per-tenant clearing.
- It does not represent a durable Commerce cart, reservation, stock hold, price lock or order commitment.
- The Billing cart summary is a presentation calculation. It is not an authoritative price quote.

### Legacy Billing checkout

- `BillingCheckoutRequest` carries tenant identity/name, cart items, invoice line items and a `double total`.
- `BillingCheckoutController` resolves a Billing domain profile and converts cart rows to invoice line items before calling the repository.
- `DemoBillingCheckoutRepository` returns a timestamp-derived `chk-...` receipt in memory. It creates no Commerce order, payment attempt, fulfillment request, durable invoice, invoice number, audit record or transactional outbox event.
- The controller clears the tenant's in-memory cart after the demo repository returns.
- The conversion utility is a useful source of legacy invoice-line composition behavior, but its input is the local demo DTO; it is not a versioned Commerce-to-Billing integration contract.

### Existing Commerce ownership

- `modules/commerce/product/models/product.dart` is the existing Commerce Product model, including product identity, SKU, description, image, category, price, unit, barcode, stock-related fields and custom attributes. It is a broad legacy model and still has `double` pricing; it is not automatically a safe Billing exact-money source.
- `ProductRoutes` already defines Commerce product catalog, workspace, pricing, lifecycle, variant, sourcing and related routes.
- `modules/commerce/cart/states/cart_providers.dart` owns the operational Commerce cart over Commerce Product and `CartItem`.
- `CheckoutSession` and `CheckoutSessionNotifier` own Commerce checkout validation and completion. They incorporate sales channel, payment selection, customer and fulfillment, then create a Commerce order.
- `CommerceCatalogProduct` is an example plugin read model projected by the host. It carries display-safe fields and a host-formatted price label; it deliberately owns neither persistence nor Product domain behavior.

## Compatibility and consumer-graph limits

The fetched Billing route registry defines `/finance/billing/products` and `/finance/billing/checkout`, and the legacy feature registry registers Billing routes through the legacy `ky_core` feature-route API. The internal `billing.dart` barrel exports a broad mixed set of Billing and adjacent surfaces.

The legacy Billing product/cart/checkout files import each other through relative imports. The repository-wide code-search endpoint returned zero matches for the distinctive Billing symbol/path queries, so those empty results are **not** treated as proof that there are no consumers. This audit does not claim a complete checkout-backed downstream import graph, runtime registration graph, generated-code graph, saved deep-link graph, external app consumer inventory or persisted-data inventory.

Before moving or deleting the Billing UI/routes, a checkout-backed scan must still enumerate:
- all Dart import/export/part references, including package URI references and generated files;
- route builders, root routers, deep links, saved navigation IDs and extension manifests;
- provider overrides, host composition and demo app entrypoints;
- tests, examples, docs and external consumers;
- persisted preferences, serialized product/cart/receipt records, backups and restore readers.

No schema migration should be inferred from the demo repositories. If persisted demo data is found, preserve or explicitly version it before retirement.

## Target boundary

| Concern | Owner | Boundary |
|---|---|---|
| Product identity, catalogue, category, variant, availability, channel assortment and commercial product lifecycle | Commerce Product | Commerce exposes versioned read/source contracts; Billing does not own a second catalogue. |
| Stock quantity, reservation, movement and warehouse fulfillment | Inventory / Warehouse / Fulfillment capabilities | Product availability is not proof of stock reservation or fulfillment commitment. |
| Operational cart and checkout session | Commerce Cart / Checkout | Commerce owns customer, sales channel, payment selection, fulfillment and order creation. |
| Pricing quote and immutable commercial snapshot | Commerce pricing / host-authorized pricing service | Billing receives a versioned, currency-explicit snapshot; it does not trust a client-calculated total. |
| Invoice draft, tax evidence, issue policy, immutable invoice and numbering | Billing | Billing converts an approved billable source into an invoice under Billing policy. |
| Receivable allocation and collection balance | Accounts Receivable | Invoice issuance does not itself create a payment or settled receivable balance. |
| Payment attempt, provider callback and settlement evidence | Payment / host adapters | Keep provider execution distinct from invoice issue and accounting posting. |

## M18 implementation gate

Recommended next implementation is not a blind file move. First run a checkout-backed reference scan and classify each candidate symbol as internal-only, app-consumed, test/example-consumed, or externally consumed. Then:
1. Mark the hard-coded Billing catalogue and in-memory checkout adapters as demo-only in API/docs and ensure they cannot be selected by a production profile.
2. Design the smallest versioned Commerce billable-source contract with stable source identity, tenant/legal-entity scope, currency, exact amounts, tax evidence/version, pricing timestamp/version and immutable line snapshot.
3. Add a Billing adapter that consumes that contract to create an invoice draft. Do not depend on Commerce's UI/Riverpod packages from Billing domain/application.
4. Retire the legacy product/cart/checkout UI only after routes, providers, tests, serialized data and host registrations have an explicit compatibility disposition.

No new `numou`, Commerce or Billing package is justified by this audit alone. No migration is safe solely because both implementations use the class name `Product` or both expose a checkout screen.
