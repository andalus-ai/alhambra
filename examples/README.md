# Alhambra Examples

Runnable and focused examples for application hosts and extension authors.

## Plugin host starter

[`plugin_host_starter/`](plugin_host_starter/README.md) is a minimal Flutter
application that constructs a trusted compiled plugin and uses
`PluginHostLifecycle` to delegate dependency-aware startup/shutdown to the
runtime coordinators.

It is a lifecycle/registration starter, not a complete workbench shell or
dynamic plugin loader.
\n## Commerce plugins\n\n[`commerce_catalog_plugin/`](commerce_catalog_plugin/README.md) demonstrates a host-injected read-only Catalog contribution.\n\n[`commerce_ordering_plugin/`](commerce_ordering_plugin/README.md) demonstrates Cart, Checkout and Order contributions with host-owned Payment and Fulfillment ports.\n