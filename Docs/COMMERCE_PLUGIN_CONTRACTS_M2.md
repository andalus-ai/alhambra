# Commerce Plugin Contracts — M2

This milestone introduces a narrow, read-only Catalog presentation adapter.
It is an executable example of the ownership rules in
[Commerce Plugin Boundaries](COMMERCE_PLUGIN_BOUNDARIES.md).

## First vertical slice

Package: `examples/commerce_catalog_plugin`

Plugin ID: `andalus.commerce.catalog`

Version: `0.1.0`

Declared capability: `commerce.catalog.read`

The plugin implements Alhambra's existing `AlhambraPlugin` contract and
registers a Catalog view and navigation contribution through `PluginContext`.
It is compiled trusted Dart code selected by the application composition root.

## Stable boundary

The plugin accepts `CommerceCatalogReader`, a host-provided read-only port.
The port returns `CommerceCatalogProduct` presentation read models. The plugin
does not import legacy Commerce repositories, providers, routes, databases or
Product domain classes.

The host adapter is responsible for:
- tenant and workspace scoping;
- authorization and visibility filtering;
- mapping Product/Catalog-owned data into the read model;
- obtaining price labels from Pricing;
- obtaining availability projections from Supply Chain;
- handling cancellation, paging and operational telemetry in a later adapter
  revision.

The initial port deliberately exposes only a bounded read operation. It does
not provide write, price mutation, stock mutation, checkout or order APIs.

## Ownership and dependency direction

```text
Alhambra Plugin API
       ^
       |
Commerce Catalog Plugin
       |
       v
CommerceCatalogReader (port)
       ^
       |
Host adapter / composition root
       |---- Product + Catalog query services
       |---- Pricing projection
       |---- Supply Chain availability projection
       |---- Host authorization / tenant context
```

The plugin owns presentation only. Product remains the master for product
identity/SKU/variants. Catalog owns channel-facing listing projections.
Pricing owns calculation and policy. Supply Chain owns inventory and stock
truth. Customer/Identity own customer identity and authorization context.

## Compatibility rules

- Plugin ID, contribution IDs and capability IDs are stable persisted contract
  identifiers; do not derive them from display names.
- Capability declaration is not authorization. Host adapters enforce policy at
  the operation boundary.
- Read models are versioned by additive evolution; breaking changes require a
  new contract/package major version.
- Do not pass database entities or mutable domain aggregates across the port.
- Keep money and currency semantics in the Pricing contract; this UI consumes a
  host-formatted label until a shared money display contract exists.
- The host controls plugin selection and lifecycle. This package does not
  download or execute arbitrary Dart code and is not a sandbox.

## Verification

The example includes widget tests for metadata, populated catalog rendering and
the empty state. Its dedicated GitHub Actions workflow runs Flutter dependency
resolution, analysis and tests. Host-level activation/contribution registration
tests remain a follow-up because they require the runtime's concrete registrar
test harness.
