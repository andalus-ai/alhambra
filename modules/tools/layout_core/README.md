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


## Asset references and manifests

`LayoutAssetReference` and `LayoutAssetManifest` define stable asset metadata using the `alhambra.layout.assets` schema v1. References contain an asset ID, open kind, MIME type, display filename, byte length and optional SHA-256/pixel dimensions. They never contain bytes, URLs, local paths or storage credentials. The manifest is ordered and unique by asset ID.

Hosts must verify uploaded bytes, MIME sniffing, limits, hashes, authorization, tenant scope, storage, offline cache and lifecycle. Node/extension properties may refer to stable asset IDs; hosts validate those IDs against the manifest. Portable package/container and binary import/export are described below.

## Reusable asset metadata (M14a)

The pure-Dart asset contract is shared by layout-capable domains:

- `LayoutAssetReference` identifies an immutable asset version without
  embedding storage URLs or binary bytes.
- `LayoutAssetMetadata` records kind, MIME type, byte length, SHA-256,
  optional intrinsic dimensions, owner scope, license, provenance and variants.
- `LayoutAssetMetadataCodec` provides strict JSON encode/decode and rejects
  unknown enum values or invalid identity/integrity metadata.

System assets have no owner ID; workspace and personal assets require one.
Hosts must derive the trusted owner scope from authenticated context rather
than accepting it as authorization from an imported document. The metadata
codec is not an upload validator, malware scanner, storage adapter or access
control boundary. A host asset repository must verify bytes against SHA-256,
inspect actual file signatures, enforce quotas and resolve references under
trusted scope.


## Reusable vector shape definitions (M14b)

- `LayoutShapeDefinition` stores versioned normalized vector paths using
  platform-neutral move, line, quadratic, cubic and close commands.
- `LayoutCompositeShapeDefinition` composes versioned shape references using
  normalized placement rectangles and rotation.
- Coordinates are normalized to 0..1; rendering and physical sizing belong to
  the consuming editor/domain adapter. No Flutter `Path`, SVG parser or
  storage implementation is included.
- Validate definitions at import/catalog boundaries. Hosts still own asset
  registration, persistence, authorization and resolution.

## Image/vector import policy and previews (M14c)

The shared LayoutAssetImportPolicy evaluates trusted inspection results for
PNG, JPEG, WebP and sanitized SVG. Configurable limits bound file bytes, raster
dimensions/pixels and SVG bytes. MIME values must come from signature/content
inspection, never directly from a client declaration.

The policy is not a decoder or security boundary. Hosts must perform safe
decoding, signature/hash verification, SVG parsing and sanitization, scanning,
authorization, quotas and storage. SVG must have no active content or external
references. LayoutAssetPreviewSpec defines bounded thumbnail and editor
preview renditions; generated previews become separately hashed immutable
asset variants. No binary data, storage URL or asynchronous asset loading is
added to the core/editor in this milestone.

## Portable export/import package (M20)

`LayoutPortablePackage` combines a canonical document, asset manifest,
explicit node-to-asset usage index and binary payloads keyed by stable asset ID.
Its JSON index uses `alhambra.layout.package` schema v1; binary bytes are
separate from the JSON index.

The package validates document/manifest identity, exact manifest/binary
membership, known node and asset references, duplicate usages, unreferenced
assets, byte lengths and optional SHA-256 digests. The host supplies the
SHA-256 function; core does not select a crypto package or use platform APIs.

Asset usage is explicit. Core does not inspect extension-owned node properties
or assume a universal `assetId` convention. Hosts/extensions provide the usage
index and validate their own property conventions.

This is an in-memory package/index contract, not a ZIP archive implementation.
Hosts own container I/O, streaming, malware scanning, MIME sniffing,
authorization, tenant scope, offline caching, retention, garbage collection
and atomic activation. No existing consumer is migrated.


## Image placement and canvas backgrounds (M14e)

`LayoutImagePlacement` stores an immutable asset ID/version, fit mode,
normalized source crop, opacity, rotation, flips and export inclusion. Node
geometry remains in `LayoutNode.geometry`. `LayoutCanvasBackground` supports
solid ARGB color, linear gradients, grid/dot/diagonal patterns and image
backgrounds. `LayoutImagePresentationCodec` validates and round-trips these
contracts without Flutter dependencies.

These are extension-owned presentation contracts, not a migration of
canonical document schema v1. Hosts must validate asset references against the
manifest and provide explicit package usage entries. The canvas painter remains
synchronous; asset resolution and decoded-image lifecycle belong to host/editor
adapters. No bytes, URLs, paths, ImageProvider or ui.Image are persisted.
