# Alhambra Layout Core

Pure-Dart primitives shared by layout-capable modules.

## Scope

The package provides framework-neutral geometry, immutable in-memory layout
editing contracts, local undo/redo snapshots and a preservation-oriented
legacy JSON compatibility boundary and the versioned canonical document codec. It has no Flutter, Riverpod, POS,
Dashboard, F&B or Restaurant dependency.

## Geometry

- `LayoutPoint`, `LayoutSize` and `LayoutRect` are immutable values.
- Call `validated()` at trust boundaries to reject non-finite coordinates and
  negative dimensions.
- Zero-sized dimensions are allowed.

## Layout document editing contract

- `LayoutDocument` is an immutable ordered collection of `LayoutNode` values.
- Operations return new snapshots: add, update, remove, duplicate and reorder.
- Node IDs are stable editor identities and unique within one document.
- `domainEntityId` is a separate optional reference. Duplicating a visual node
  creates a new editor ID and clears the domain reference by default.
- Component kind is an open string; extension properties remain opaque JSON.
- Each changed operation increments the in-memory revision.

`LayoutDocumentHistory` provides local snapshot-based undo/redo. Undo/redo
restore content while keeping the revision monotonic. This history is not
durable audit, server concurrency control or collaboration.

## Legacy JSON compatibility

`LegacyLayoutCodec` preserves raw legacy layout objects and the known
`kaysir.layout.export` wrapper at schema version 1, including unknown fields.
`LegacyLayoutView` exposes common metadata and valid geometry without changing
the raw payload or inventing missing defaults. The original
`LegacyLayoutDocument` remains the source of truth for re-encoding.

## Compatibility limits

No existing POS, Dashboard or Restaurant consumer is migrated. Production
compatibility still requires real saved-layout exports and round-trip
comparisons against the legacy serializers. Persistence, authorization,
tenant scope, server revisions, domain placement validation, presentation
rendering and realtime collaboration belong to host/domain/editor layers.

## Canonical persistence

`CanonicalLayoutCodec` reads and writes the new `alhambra.layout.document` schema v1. It round-trips ordered nodes, editor labels/groups, visibility/locking, geometry, optional domain references and opaque extension properties. Missing visibility/locking fields default to visible/unlocked. The codec rejects unknown schema identifiers, unsupported versions, malformed geometry and duplicate node IDs. It deliberately omits local revision counters, selection, viewport, gesture drafts and undo/redo history.

Canonical v1 is a new format; it does not automatically migrate legacy POS payloads. `LegacyLayoutCodec` remains the lossless compatibility path. Hosts must obtain real consumer exports and add migration/round-trip characterization before switching production persistence.
