# Catalog module (legacy migration boundary)

This directory contains legacy Riverpod Catalog filters and is not an independently installable Alhambra plugin.

## Ownership

- Catalog owns published listing/query/filter behavior and storefront browsing.
- Product owns product identity, SKU, variants, categories and product master data.
- Pricing owns price calculation and policy.
- Supply Chain owns stock and availability truth.
- Cart owns cart-line state; Checkout orchestrates the transition to an Order.
- Identity/Security and the host own authenticated access context.

## Current implementation

- `states/catalog_provider.dart` is the canonical legacy provider implementation.
- `states/ecommerce_catalog_provider.dart` is a deprecated forwarding export retained for old imports. New imports should use `catalog_provider.dart`.
- The canonical providers read the legacy Product Riverpod provider and filter the already-loaded product list in memory. This is a compatibility UI path, not a bounded, tenant-scoped production query service.

The legacy Product provider is coupled to Kaysir-owned state and static REST services. Its Product model mixes product master data with price, stock-count and UI/cart fields. It does not expose an explicit tenant/workspace-scoped query contract. Do not connect it directly to the Alhambra Catalog plugin or treat cached state as an authorization boundary.

## Plugin migration

The compiled plugin example is in
[`examples/commerce_catalog_plugin`](../../../examples/commerce_catalog_plugin).
The plugin receives only a host-injected read port and must not import this
directory, Riverpod, `ky_core`, Product persistence models or backend clients.

A production host adapter may be added only after the owning Product/Catalog
service provides trusted tenant/workspace authorization, channel visibility,
bounded query/pagination and a projection that composes Pricing and Supply
Chain read models. See
[`Docs/architecture/commerce/COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md`](../../../Docs/architecture/commerce/COMMERCE_CATALOG_LEGACY_INTEGRATION_M4.md)
and
[`Docs/architecture/commerce/COMMERCE_CATALOG_PROVIDER_BOUNDARY_M3.md`](../../../Docs/architecture/commerce/COMMERCE_CATALOG_PROVIDER_BOUNDARY_M3.md).

The M5 source audit confirms that the current Identity package provides reusable principals and authorization decisions, but the inspected public contracts do not yet establish a typed tenant/workspace context or channel-publication policy. The legacy Product provider and POS-bound channel presets are not production query/authorization services. Read
[`Docs/architecture/commerce/COMMERCE_CATALOG_HOST_AUTHORIZATION_M5.md`](../../../Docs/architecture/commerce/COMMERCE_CATALOG_HOST_AUTHORIZATION_M5.md)
before adding a host adapter. Do not connect the Catalog plugin to legacy providers.

Do not delete the deprecated forwarding export or legacy routes until import,
export, deep-link, provider and route-consumer audits plus regression tests
prove compatibility.
