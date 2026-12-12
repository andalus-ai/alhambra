# Tenun Chart Integration — M2

Status: **merged and validated by the dedicated Tenun Charts CI workflow**. The repository-wide architecture guardrail remains independently failing on pre-existing imported module boundaries; see the M2 pull request for the recorded run evidence.

Alhambra delegates chart rendering to the separately maintained Tenun project.
The new `packages/alhambra_charts_tenun` package is a thin compiled-plugin
integration. It is not a fork, chart engine, or replacement for Tenun.

## 1. Package choice

The integration depends on `tenun: ^0.1.3` and consumes
`package:tenun/tenun.dart`, the published Apache/free-tier charting surface.
Tenun itself depends on `tenun_core`; Alhambra does not directly depend on
that transitive implementation package.

This follows Tenun's published package-split guidance:

- `tenun` — Apache/free-tier charting surface and standard chart bundles.
- `tenun_core` — shared core rendering/configuration API underneath Tenun.
- `tenun_pro` — separate commercial financial and enterprise add-ons. Not a
  default dependency; a host must explicitly opt in and satisfy its license.
- `tenun_3d_core` — separate 3D chart package. Not a default dependency;
  current deployment requirements include loopback HTTP cleartext setup on
  Android, embedded-view configuration on iOS, and a model-viewer script on web.

References:
- [Tenun API](https://pub.dev/documentation/tenun/latest/)
- [Tenun Core API](https://pub.dev/documentation/tenun_core/latest/)
- [Tenun Pro API](https://pub.dev/documentation/tenun_pro/latest/)
- [Tenun 3D Core API](https://pub.dev/documentation/tenun_3d_core/latest/)

## 2. Alhambra boundary

`alhambra_charts_tenun` owns only:

- a host-facing `TenunChartCatalog` read port;
- an immutable chart presentation definition carrying Tenun JSON;
- a bounded adapter for host query functions;
- a Tenun-backed chart view;
- an `AlhambraPlugin` that contributes a view and navigation entry;
- an explicit host-startup helper for registering Tenun's standard core bundle.

The host/application owns analytics/report definitions, tenant and principal
authorization, data access, and compiled plugin selection. Tenun owns chart
configuration semantics, registry, chart implementations, rendering,
sampling, interaction, and export.

The adapter rejects malformed/non-JSON payload values, non-finite numbers,
untrimmed or empty IDs, duplicate IDs, and oversized result pages. It returns
immutable snapshots; it does not attempt to reinterpret Tenun's chart schema.

## 3. Global registry lifecycle

Tenun chart registration mutates a process-wide registry. Therefore
`registerAlhambraTenunCoreCharts()` is an explicit host bootstrap call, not a
side effect of plugin activation. Call it once before chart views are built.
Plugin deactivation must not pretend to unregister global chart types or
remove registry state owned by other host integrations.

Hosts may register narrower Tenun bundles themselves and omit the helper.

## 4. Optional Pro and 3D integrations

Do not add `tenun_pro` or `tenun_3d_core` to the default package dependency
set:

- Pro is a commercial product surface with license/entitlement configuration.
  A future `alhambra_charts_tenun_pro` adapter should be a separate optional
  package, activated only by hosts with the appropriate entitlement.
- 3D rendering has native/web platform setup and loopback-server implications.
  A future `alhambra_charts_tenun_3d` adapter should be independently
  selectable and covered by platform integration tests.

The standard Alhambra package must remain usable without either dependency.

## 5. Legacy chart tree migration

`design_system/components/chart/` is now a legacy sample gallery, not the
source of truth for chart rendering. New chart types, chart painters, export
engines, chart registries, sampling algorithms, and chart-specific domain
models must be added to Tenun—not copied into Alhambra.

Dashboard-specific compositions should consume Tenun widgets via the optional
integration or a host-owned adapter. Keep existing screens intact until all
consumers are mapped and a host migration is verified.

## 6. Verification status and next work

The package includes definition immutability/bounds tests and a plugin
activation/deactivation lifecycle test. The dedicated Tenun Charts workflow passed pub resolution, formatting, analysis
with fatal infos, and the package test suite for the M2 integration. The
repository-wide package architecture guardrail still reports unrelated legacy
boundary findings; those findings were not suppressed by the chart integration.
A consuming product must still run a host-level build with its own analytics
adapter and selected chart bundles.

Next milestone should add a host example that injects a real analytics query,
verify the package against the current pub.dev release, and migrate one
dashboard chart composition while retaining a compatibility path.
