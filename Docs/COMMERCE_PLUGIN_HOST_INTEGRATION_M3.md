# Commerce Catalog Host Integration — M3

M3 makes the Catalog example exercise the actual Alhambra runtime lifecycle and
adds a bounded host query adapter. It builds on
[Commerce Plugin Boundaries](COMMERCE_PLUGIN_BOUNDARIES.md) and
[Commerce Plugin Contracts — M2](COMMERCE_PLUGIN_CONTRACTS_M2.md).

## Host query adapter

`CommerceCatalogReaderAdapter` implements the plugin's read-only port by
delegating to a host-supplied `CommerceCatalogProductQuery` callback.

The adapter:
- accepts only bounded page sizes (1–100);
- rejects empty or duplicate product IDs from a malformed projection;
- returns an immutable result list;
- does not receive database handles, repositories, tenant IDs or authorization
  tokens.

The callback must be implemented by the host's authorized Product/Catalog
application service. That service must derive tenant and workspace scope from
the authenticated host context, enforce catalog visibility, and compose
Pricing and Supply Chain projections. A caller-supplied tenant ID is not an
authorization boundary.

The adapter is deliberately not a replacement for the Product or Catalog
domain services. It is the presentation-side anti-corruption seam.

## Runtime lifecycle integration

The package test suite constructs `ExtensionRuntime` and `PluginManager`,
activates `CommerceCatalogPlugin`, and verifies that both the Catalog view and
navigation contribution are registered. It then deactivates the plugin and
verifies that both contributions are removed.

This tests the host's real contribution registrars and cleanup behavior,
rather than only asserting metadata or rendering the widget in isolation.

## UI query lifecycle

The Catalog view caches its in-flight/completed read Future across parent
rebuilds, reloads when its reader instance changes, and exposes an explicit
retry action after a failed read. This avoids accidentally repeating host
queries on unrelated workbench rebuilds.

## Shared Plugin API prerequisite fix

The Catalog test exposed a compile failure in the shared plugin API's storage
maintenance policy contract. The policy declared a `const` constructor while
performing runtime validation with conditional branches and thrown
`ArgumentError` values; it also referenced maintenance request and health
types without importing their defining libraries.

The policy now uses a validating factory with a private const value constructor,
and imports its referenced contracts explicitly. Existing policy tests retain
their validation expectations and now instantiate the factory normally.

## Verification

The Commerce Catalog workflow:
- resolves and analyzes the example package;
- runs Catalog widget, adapter and host lifecycle tests;
- runs the shared Plugin API contract tests.

The repository-wide package architecture inventory remains a separate,
existing cleanup stream. Its current failures identify undeclared dependencies
and relative imports in unrelated legacy module packages; this milestone does
not suppress or rewrite those findings.
