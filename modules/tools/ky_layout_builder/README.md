# Layout builder tooling

**Status:** legacy implementation under consolidation; not yet a supported standalone plugin package.

This directory currently contains two byte-identical source trees. The nested Flutter package is template scaffolding and is not a valid public API boundary. Do not add features to both copies.

## Current locations

- `../layout_builder/` — legacy source-only copy.
- `ky_layout_builder/lib/layout_builder/` — duplicated implementation inside a generated Flutter package.
- `ky_layout_builder/lib/ky_layout_builder.dart` — generated Calculator scaffold, not the editor API.

The M2 audit compared all 111 tracked relative-path files: every pair has an identical Git blob hash. This confirms duplicated source, but not consumer or persistence compatibility. Neither tree is safe to delete based on that comparison alone.

## Target ownership

The intended architecture is:

- `alhambra_layout_core` — pure-Dart, platform-neutral document and geometry contracts.
- `alhambra_layout_editor` — optional Flutter editor interactions and reusable canvas UI.
- POS, Dashboard and Restaurant own their separate component catalogs, property schemas, renderers, inspectors, bindings and domain validation.

See [M3 architecture and package ownership](../../../Docs/architecture/LAYOUT_BUILDER_ARCHITECTURE_M3.md), [M2 consumer and compatibility audit](../../../Docs/architecture/LAYOUT_BUILDER_CONSUMER_AUDIT_M2.md), [M1 contracts](../../../Docs/architecture/LAYOUT_BUILDER_CONTRACTS_M1.md), and [M0 foundation audit](../../../Docs/architecture/LAYOUT_BUILDER_FOUNDATION_AUDIT_M0.md).

## Rules while migration is in progress

- Do not add new capabilities to both duplicated trees.
- Do not publish or advertise `ky_layout_builder` as plugin-ready.
- Do not remove either tree until all consumers, routes, providers, generated sources and persisted formats are traced.
- Do not add an assumed `ky_builder_shared` dependency; locate its authoritative owner first.
- Do not move POS catalog/renderer semantics into the shared core.
- Keep persisted document data separate from editor-session state.
- Preserve unknown extension kinds and opaque properties during compatibility migration.

## Verification status

The full source-tree hash comparison and targeted source/package inspection are documented in M2/M3. A local dependency graph, Dart/Flutter analyzer, formatter, unit tests and widget tests have not yet been run. M4 must add characterization fixtures before source extraction.
