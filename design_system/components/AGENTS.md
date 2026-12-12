# Legacy Component Migration Instructions

These instructions apply to `design_system/components/**`. They supplement the
repository-level `AGENTS.md`; they do not make this source tree a publishable
Dart package or override package ownership rules.

## Current status

This tree is imported legacy/reference UI source. It currently has no
`design_system/pubspec.yaml` or root `pubspec.yaml`. Do not claim that it is
an independently resolvable Flutter package, and do not add dependencies or
run package checks as though it were one.

The maintained plugin reference is
`examples/commerce_catalog_plugin`. Follow its use of the existing
`AlhambraPlugin`, `PluginContext`, contribution registrars, and injected
host ports. Do not create another module lifecycle, route registry, service
locator, or plugin base class.

## Ownership and dependency rules

- Keep domain aggregates, persistence entities, repository implementations,
  authentication credentials, payment execution, inventory mutation, and
  business workflows in their owning product/backend.
- Keep Alhambra-owned code neutral. Never import `kasir`, `syirkah`,
  `kayys_components`, or another downstream product namespace from a reusable
  Alhambra package.
- Reusable widgets receive immutable presentation data and callbacks.
  Host-owned adapters supply authorized data and commands.
- Use the existing plugin API for view, navigation, command, settings, toolbar,
  and other contributions. The host application chooses compiled plugin
  instances and bundles.
- Plugin capability declarations and navigation visibility are not
  authorization. The host/backend must authorize every protected operation.
- Keep platform-specific integrations optional and behind narrow adapters.

## Consolidation rules

- Before adding a widget/model/service, search this tree and existing Alhambra
  packages for an existing owner.
- Keep one canonical contract per concept. Do not copy a domain model into
  another feature folder to simplify imports.
- Treat account/profile presentation separately from authentication and
  authorization. Never expose password fields in profile presentation DTOs.
- Keep Cart, Checkout, Order, Pricing, Promotion, and Payment as separate
  responsibilities. Checkout composes ports; it must not become a second
  owner of cart/order/payment state.
- Keep reusable chart primitives independent of dashboard composition.
- Preserve distinct visual experiences when they serve different workflows;
  consolidate shared behavior and contracts rather than flattening screens.
- Do not delete or rename a legacy path until imports, exports, routes,
  generated files, tests, and downstream consumers have been audited. Prefer
  a temporary compatibility export where it is safe and meaningful.

## Plugin migration checklist

For each candidate capability:

1. Confirm product/domain ownership and identify all current consumers.
2. Identify the smallest cohesive UI capability and its public presentation
   contract.
3. Define stable namespaced plugin, view, navigation, and capability IDs.
4. Implement a compiled `AlhambraPlugin` using the existing Plugin API.
5. Inject host-authorized read/query/command ports; do not pass repositories,
   database handles, credentials, or tenant IDs into widgets.
6. Register contributions only in `activate`; release plugin-owned resources
   in `deactivate`.
7. Test metadata, activation, contribution registration, duplicate activation,
   activation failure cleanup, deactivation, empty/loading/error states, and
   adapter validation.
8. Add the capability to a host-owned bundle only when the host explicitly
   opts in.
9. Add a package manifest and declared dependencies only after the extraction
   boundary and dependency graph are verified.
10. Run formatter, analyzer, package tests, architecture checks, and a real
    host integration test in the complete workspace.

## Forbidden shortcuts

- Do not wrap a legacy `Module` or GoRouter branch and call it a plugin without
  removing its hidden router/service dependencies.
- Do not import a legacy module into `alhambra_ui`.
- Do not introduce arbitrary downloaded Dart execution.
- Do not suppress package-architecture failures or invent missing manifests.
- Do not report a component as migrated until its source compiles against the
  public API and the host lifecycle tests pass.
