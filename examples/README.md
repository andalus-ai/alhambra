# Alhambra Examples

Runnable and focused examples for application hosts and extension authors.

## Plugin host starter

[`plugin_host_starter/`](plugin_host_starter/README.md) is a minimal Flutter
application that constructs a trusted compiled plugin and uses
`PluginHostLifecycle` to delegate dependency-aware startup/shutdown to the
runtime coordinators.

It is a lifecycle/registration starter, not a complete workbench shell or
dynamic plugin loader. It also includes a host-side navigation adapter with
canonical Home/Admin/Workspace deep-link parsing, route restoration and
owner-checked command-backed destinations; hosts remain responsible for wiring
the parser into their app router and persisting any allowed presentation state.

## Commerce plugins

[`commerce_catalog_plugin/`](commerce_catalog_plugin/README.md) demonstrates
a host-injected read-only Catalog contribution and plugin-owned synthetic demo
fixtures through `DemoDataContributor`.

[`commerce_ordering_plugin/`](commerce_ordering_plugin/README.md) demonstrates Cart, Checkout and Order contributions with host-owned Payment and Fulfillment ports.
- [`commerce_pos_plugin/`](commerce_pos_plugin/README.md) demonstrates a host-composed POS terminal shell that delegates sale launch to shared commerce capabilities.
- [`commerce_pos_hardware_plugin/`](commerce_pos_hardware_plugin/README.md) demonstrates optional scanner, receipt-printer and cash-drawer host ports with a read-only hardware status contribution.
- [`commerce_pos_hardware_mobile_adapter/`](commerce_pos_hardware_mobile_adapter/README.md) provides an optional Android/iOS camera scanner adapter for the existing POS scanner port.
- [`commerce_pos_mobile_host/`](commerce_pos_mobile_host/README.md) demonstrates host-owned scanner composition, explicit permission timing, foreground lifecycle handling and deterministic disposal.
