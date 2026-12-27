# Commerce Catalog provider boundary reconciliation — M3

Status: **legacy provider consolidation already present on main; documentation and ownership reconciliation**
Baseline: `main` at `7e400c17f9d3a5fb77a04e5eebf88803bb143b4c`

## Result

The Catalog provider duplication identified in earlier audit notes has already been resolved in source:

- `states/catalog_provider.dart` is the canonical legacy Riverpod implementation.
- `states/ecommerce_catalog_provider.dart` is a deprecated forwarding export to the canonical file.
- The compatibility file preserves the old import path; it contains no second provider implementation.
- The two files are not byte-for-byte duplicates. The earlier M2/M4 descriptions that still say they are identical are historical and must not be used as the current source state.

The current canonical provider still watches the legacy `productsProvider` and filters its loaded `Product` collection in memory. This is acceptable only as a transitional legacy UI implementation, not as the production Catalog plugin's query service.

## Product boundary findings

The current legacy Product model combines several concerns:

- Product identity and descriptive master data: ID, name, description, SKU, barcode, category, unit and attributes.
- Commercial price: `price`.
- Stock and stock-count state: `stockQuantity`, `actualStock`, `currentStock`, `systemStock`, `lastChecked`.
- Cart/UI state: `quantity`, `isSelected`, `isliked`, `shortcutKey`.

The legacy Product provider also imports Kaysir-owned state and static REST infrastructure, and exposes stock mutation methods. It is therefore not a neutral Product application contract and must not be promoted as the Catalog plugin's backend adapter.

Do not extract a Product package from this model verbatim. First define Product master identity and lifecycle separately from Pricing, Inventory availability, cart-line quantity and presentation state. Keep the old model as a migration DTO until all serializers, persisted snapshots and consumers have been traced.

## Plugin seam

The existing `examples/commerce_catalog_plugin` is the intended plugin-side boundary:

- `CommerceCatalogReader` is a read-only host-provided port.
- `CommerceCatalogReaderAdapter` bounds page size and validates returned IDs.
- The host query callback owns trusted access context and authorization.
- The plugin does not import legacy Commerce Product, Riverpod, `ky_core`, repositories or backend clients.

The seam is not yet a production integration. The repository does not currently establish a verified tenant/workspace-scoped Product/Catalog application query service that composes Catalog visibility, Pricing labels and Supply Chain availability. Do not implement a fake adapter over `productsProvider`.

## Ownership decisions

| Concern | Owner |
|---|---|
| Product identity, SKU, variants, descriptive master data | Product capability (current source is transitional) |
| Channel publication, listing, search and catalog browsing projection | Commerce Catalog |
| Price calculation and price policy | Pricing |
| Stock, reservation and availability truth | Supply Chain Inventory |
| Cart-line quantity and cart state | Commerce Cart |
| Authenticated principal, tenant/workspace and authorization context | Host / Identity / Security |
| Plugin view and lifecycle composition | Commerce Catalog plugin |

## Safe next implementation

1. Define a pure-Dart Product master read projection only after confirming the existing Product capability contracts and catalog registration; do not create a second Product package.
2. Define a bounded query contract with search, category, cursor/page semantics and stable product IDs. Authorization and channel visibility must be enforced by the owning host service before rows reach the plugin.
3. Compose formatted price and availability from Pricing and Supply Chain read models; never treat legacy Product fields as authoritative.
4. Add host adapter contract tests for missing context, cross-tenant isolation, unpublished channel products, duplicate IDs, bounded pagination and partial dependency failures.
5. Migrate one route/consumer at a time. Keep the deprecated forwarding export until a complete checkout-backed import/route/provider/persistence trace proves it unused.

## Verification and limitations

- Current provider and Product source files inspected on the baseline above.
- Current provider compatibility export confirmed directly from source.
- Existing Catalog plugin reader and host composition README inspected.
- GitHub code search returned no usable complete reference inventory; this is not evidence that there are no consumers.
- No local checkout was available in this task, so Dart formatting, analyzer and Flutter tests were not run.
- No production source, package manifest, route, persisted schema or import path is moved or deleted by this reconciliation.
