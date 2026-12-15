# Layout builder tools

**Status:** legacy/source-tree audit in progress; not yet a supported standalone plugin package.

This area contains layout-builder implementation sources and is the proposed home for the reusable layout editing foundation. Read the [M0 foundation audit](../../../Docs/architecture/LAYOUT_BUILDER_FOUNDATION_AUDIT_M0.md), [M1 contracts](../../../Docs/architecture/LAYOUT_BUILDER_CONTRACTS_M1.md), and [M2 consumer/compatibility audit](../../../Docs/architecture/LAYOUT_BUILDER_CONSUMER_AUDIT_M2.md) before changing or moving code.

## Current source locations

- `layout_builder/` — legacy/source-only tree containing the POS-oriented builder implementation and a shared-builder adapter.
- `ky_layout_builder/` — nested Flutter package directory containing a second copy of the builder sources under `lib/layout_builder/`.

Sampled model and adapter files in those trees have identical Git blob hashes. The full trees have since been compared: all 111 tracked relative-path files are byte-identical by Git blob hash. This does not prove consumer or persistence compatibility; see M2. Do not delete, rename or bulk-move either path.

## Intended ownership

The long-term direction is one shared, domain-neutral geometry/editor foundation with independent extensions:

- POS catalog and renderer.
- Dashboard widget catalog, composition rules and Tenun-backed visualizations.
- Restaurant physical-space catalog and renderer.

The shared foundation must not own POS product/cart behavior, dashboard metric semantics, restaurant tables/seats, or domain persistence. Domain IDs must remain separate from editor-node IDs.

## Package readiness

The current `ky_layout_builder` manifest, public barrel, README and test still contain generated Flutter-template scaffolding. Its nested implementation is not yet exposed as a supported public API. The shared-builder adapter also imports `package:ky_builder_shared/ky_builder_shared.dart`, which is not declared by this package and was not found as a package path in the inspected repository tree.

Do not treat this directory as plugin-ready until its public API, dependencies, supported SDK range, tests and host composition are established.

## Verification

Run checks from the eventual owning package/workspace after inspecting its SDK constraints and dependencies. Before retiring legacy paths, complete the import/export, route, provider, serialization, persistence and consumer audit described in the M0 document.
