# Commerce Catalog Legacy Integration — M4

Status: **integration seam audited; legacy service hookup intentionally gated**.

M4 follows the successful M3 host/runtime integration. It audits the current
legacy Product/Catalog implementation and records the exact adapter boundary
required before a production host may connect it to the compiled Catalog
plugin.

## Findings from the current main branch

The Catalog providers in
`modules/commerce/catalog/states/catalog_provider.dart` and
`ecommerce_catalog_provider.dart` are byte-for-byte duplicates. Both read
`productsProvider` from the legacy Product module and perform in-memory
search/category filtering.

The Product provider in
`modules/commerce/product/states/product_provider.dart` is not a suitable
production plugin query service:

- It is a Riverpod `StateNotifierProvider`, not an application-service port.
- It imports `ky_core`-owned product state and static `RestClientService`
  infrastructure.
- It loads `/products` without an explicit tenant/workspace/access argument
  at the call site.
- Its state includes stock fields and it exposes stock mutation methods,
  which must not become Catalog-owned behavior.
- Its current read path does not expose a typed query result, cursor, channel
  visibility policy, or authorization decision to the Catalog boundary.

The legacy Product model also combines product master fields, display price,
and stock quantities. The Catalog plugin's read model deliberately avoids
importing that type.

## Integration decision

Do **not** wire the plugin to `productsProvider` directly, and do not create
a convenience adapter that treats the currently loaded Riverpod state as
proof of tenant authorization. The repository does not yet expose a verified,
tenant-scoped Product/Catalog application query service suitable for this
purpose.

The M3 `CommerceCatalogReaderAdapter` remains the correct plugin-side
anti-corruption adapter. A production host should inject its callback only
after it can obtain a trusted access context and call an owning service that
enforces tenant, workspace, channel publication and product visibility rules.

The callback may capture trusted host context in the composition root. It must
not accept tenant IDs, user IDs, credentials or permission flags supplied by
the Catalog widget or plugin caller.

## Required host query contract

The owning Product/Catalog service must provide these semantics:

1. Derive principal and tenant/workspace scope from authenticated host context.
2. Enforce catalog/channel visibility before returning any product projection.
3. Apply search, category and pagination in the owning query service, not by
   downloading an unbounded product collection into the plugin.
4. Return stable product IDs and immutable display projections.
5. Obtain price labels from Pricing and availability from Supply Chain; do not
   interpret legacy Product.price or stock fields as authoritative.
6. Return only fields required by Catalog presentation. Do not expose
   persistence entities, provider objects, access tokens or mutable aggregates.
7. Fail closed when access context or a required authorization decision is
   unavailable.

## Migration plan

- First establish a tenant-scoped Product/Catalog query service in the owning
  application/service layer, with contract tests for cross-tenant isolation.
- Add a host-owned adapter that maps that service's projection into
  `CommerceCatalogProduct` and captures trusted access context.
- Compose the adapter into `CommerceCatalogPlugin` from the host composition
  root; keep the plugin package free of `ky_core`, Riverpod and backend imports.
- Add host integration tests proving unauthorized and cross-tenant products
  are never returned, and that price/availability are supplied by their owners.
- Only then migrate the legacy Catalog route to the plugin contribution.
  Preserve old route/import compatibility until a repository-wide reference
  audit and route regression tests prove removal is safe.

## Explicitly out of scope

This milestone does not migrate product administration, product persistence,
catalog publishing, pricing, inventory, cart, checkout, POS or marketplace.
It does not delete either duplicate provider: code search did not provide a
complete reference inventory, so deleting or replacing an import path would be
unsafe.

## Verification status

- M3 Catalog plugin analyze/tests and shared Plugin API contract tests: passed
  in [Commerce Catalog workflow run 48927665722](https://github.com/andalus-ai/alhambra/actions/runs/48927665722).
- Repository-wide Package Architecture Guardrails: failed on existing
  unrelated legacy package boundary violations; not treated as a Catalog
  plugin failure.
- M4 legacy provider integration: blocked pending a tenant-scoped owning
  query service. No unsafe provider hookup is claimed by this milestone.
