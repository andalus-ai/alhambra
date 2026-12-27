# Commerce Catalog query contract and legacy integration — M4

Status: **plugin query contract implemented; production host service remains gated**.

M4 strengthens the existing Catalog plugin's host-injected read boundary. It
does not create a Product domain package, connect legacy Riverpod state to the
plugin, or claim that a production Product/Catalog application service exists.

## Current source reconciliation

The current main branch has already consolidated the old provider duplication:

- `modules/commerce/catalog/states/catalog_provider.dart` is the canonical
  legacy provider implementation.
- `modules/commerce/catalog/states/ecommerce_catalog_provider.dart` is a
  deprecated forwarding export, not a second provider implementation.
- The canonical provider still reads legacy `productsProvider` state and
  filters its already-loaded collection. This remains a transitional UI path,
  not a bounded tenant-scoped application query service.

Earlier audit text that described the two providers as byte-for-byte
duplicates is historical and superseded by the M3 reconciliation.

## Implemented plugin contract

The existing example package now defines a typed page query rather than a
single unfiltered list read:

- `CommerceCatalogPageRequest`: bounded page size, optional search term,
  optional category ID and opaque continuation cursor.
- `CommerceCatalogPage<T>`: immutable page items and optional next cursor.
- `CommerceCatalogReader.readPage`: plugin-facing read-only port.
- `CommerceCatalogReaderAdapter`: validates page bounds, normalizes filters,
  rejects blank cursors, oversized responses, blank/duplicate IDs and returns
  immutable results.
- Demo reader maps only synthetic, namespaced demo fixtures through the same
  page contract.

The view consumes the first bounded page. The query contract is ready for
host-side pagination/search UI to be added incrementally; it does not yet
implement interactive filters or next-page controls in the view.

## Ownership and trust boundaries

| Concern | Owner |
|---|---|
| Product identity, SKU, variant and descriptive master data | Product capability (legacy source remains transitional) |
| Channel publication, listing, search and catalog browsing projection | Commerce Catalog |
| Price calculation, tax/discount policy and price labels | Pricing / host query composition |
| Stock, reservation and availability truth | Supply Chain Inventory |
| Cart-line quantity and cart state | Commerce Cart |
| Principal, tenant/workspace and authorization context | Host / Identity / Security |
| Plugin lifecycle and UI composition | Alhambra Plugin Runtime / host |

The request's search/category/cursor values are query inputs, not credentials
or authorization claims. The host must derive principal and tenant/workspace
from authenticated context. It must enforce channel publication and
visibility before returning any projection. A channel identifier selected by
a caller must never widen access.

Opaque cursors must be bound by the host to the authenticated scope and query
shape, and should be integrity-protected, expiring and rejected when stale or
replayed outside that scope. The plugin never decodes, signs or manufactures
them.

The host query composes display fields from their canonical owners. Legacy
Product price and stock fields are not authoritative sources for Pricing or
Supply Chain.

## Production integration remains gated

The repository still does not establish a verified tenant/workspace-scoped
Product/Catalog application query service. Therefore:

- Do not adapt `productsProvider` or its cached state as the plugin reader.
- Do not accept tenant, workspace, principal, permission or credential values
  from plugin widgets or query filters.
- Do not create a parallel Product package from the legacy mixed model.
- Do not expose Product persistence entities or stock mutation methods to
  Catalog.
- Do not claim that the example demo query is a production integration.

Before production host composition, require:
1. A canonical Product master projection and owning query service.
2. Trusted host context and fail-closed tenant/workspace authorization.
3. Channel publication/visibility policy enforced before projection.
4. Bounded, deterministic pagination with scope/query-bound opaque cursors.
5. Price and availability projections from Pricing and Supply Chain owners.
6. Contract tests for cross-tenant isolation, unpublished products, cursor
   scope mismatch/expiry, stable ordering, duplicate IDs and partial failures.
7. Host integration tests proving the plugin has no legacy `ky_core`,
   Riverpod, backend repository or database dependency.

## Verification

- Added adapter contract tests for filter normalization, page bounds,
  immutable results, opaque cursors, oversized pages, duplicate IDs and
  malformed demo fixtures.
- Existing plugin activation/deactivation and view tests are updated for the
  new read port.
- No local checkout was available during this change; Dart formatting,
  analyzer and Flutter tests have **not** been run here. The PR CI run is the
  required executable verification.
- No legacy provider, route, persisted schema or package ownership was moved
  or deleted.
