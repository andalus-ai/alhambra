# Catalog module (legacy migration boundary)

This directory currently contains legacy Riverpod Catalog filters, not an
independently installable Alhambra plugin.

## Ownership

- Catalog owns published listing/query/filter behavior and storefront browsing.
- Product owns product identity, SKU, variants, categories and product master
  data.
- Pricing owns price calculation and policy.
- Supply Chain owns stock and availability truth.
- Identity/Customer and the host own authenticated access context.

## Current implementation

Both `states/catalog_provider.dart` and
`states/ecommerce_catalog_provider.dart` currently contain identical
providers. They read the legacy Product Riverpod provider and filter the
already-loaded product list in memory. They are retained until a complete
import/route reference audit is available.

The legacy Product provider is coupled to `ky_core` and static REST services;
it does not expose an explicit tenant/workspace-scoped query contract. Do not
connect it directly to the Alhambra Catalog plugin or treat its cached state
as an authorization boundary.

## Plugin migration

The compiled plugin example is in
[`examples/commerce_catalog_plugin`](../../../examples/commerce_catalog_plugin).
The plugin receives only a host-injected read port and must not import this
directory, Riverpod, `ky_core`, Product persistence models or backend clients.

A production host adapter may be added only after the owning Product/Catalog
service provides trusted tenant/workspace authorization, channel visibility,
bounded query/pagination and a projection that composes Pricing and Supply
Chain read models. See
[`Docs/COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md`](../../../Docs/COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md).

Do not delete duplicate providers or legacy routes until import, export,
deep-link and route-consumer audits plus regression tests prove compatibility.
