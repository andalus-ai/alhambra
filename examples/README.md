# Alhambra Examples

Runnable and focused examples for application hosts and extension authors.

## Plugin host starter

[`plugin_host_starter/`](plugin_host_starter/README.md) is a minimal Flutter
application that constructs a trusted compiled plugin and uses
`PluginHostLifecycle` to delegate dependency-aware startup/shutdown to the
runtime coordinators.

It is a lifecycle/registration starter, not a complete workbench shell or
dynamic plugin loader.

## Commerce plugins

[`commerce_catalog_plugin/`](commerce_catalog_plugin/README.md) demonstrates a host-injected read-only Catalog contribution.

[`commerce_ordering_plugin/`](commerce_ordering_plugin/README.md) demonstrates Cart, Checkout and Order contributions with host-owned Payment and Fulfillment ports.
- [`commerce_pos_plugin/`](commerce_pos_plugin/README.md) demonstrates a host-composed POS terminal shell that delegates sale launch to shared commerce capabilities.
- [`commerce_pos_hardware_plugin/`](commerce_pos_hardware_plugin/README.md) demonstrates optional scanner, receipt-printer and cash-drawer host ports with a read-only hardware status contribution.
