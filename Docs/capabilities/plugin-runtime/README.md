# Plugin API and runtime

**Owner:** Alhambra plugin API, runtime and host packages.

The API defines contribution and lifecycle contracts; the runtime implements
plugin activation/composition; the host coordinates application lifecycle and
resources. The host selects compiled plugins and supplies trusted services.
Plugin visibility is not authorization.

- [Foundation, UI and plugin package ownership M5](../FOUNDATION_UI_PLUGIN_PACKAGE_MAP_M5.md) — package roles, dependency direction, public entrypoints, host/runtime distinction and current Flutter coupling.
- [Plugin developer guide](../../PLUGIN_DEVELOPER_GUIDE.md)
- [Bundle composition](../../PLUGIN_BUNDLE_COMPOSITION.md)
- [Packaging and discovery conformance](../../PLUGIN_PACKAGING_AND_DISCOVERY_CONFORMANCE.md)
- [Capability negotiation](../../PLUGIN_CAPABILITY_NEGOTIATION.md)
- [Lifecycle checkpoints](../../PLUGIN_LIFECYCLE_CHECKPOINTS.md)
- [Host readiness and health](../../PLUGIN_HOST_READINESS_AND_HEALTH.md)
- [Navigation M9](../../PLUGIN_DRIVEN_NAVIGATION_M9.md)
- [Capability map](../README.md)
