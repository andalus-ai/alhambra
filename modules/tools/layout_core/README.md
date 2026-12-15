# Alhambra Layout Core

Pure-Dart primitives shared by layout-capable modules.

## Scope

The package provides framework-neutral geometry, immutable in-memory layout
editing contracts, local undo/redo snapshots, lossless legacy JSON
compatibility, canonical document persistence, asset metadata and portable
package validation. It has no Flutter, Riverpod, POS, Dashboard, F&B or
Restaurant dependency.

## Geometry and editing

- `LayoutPoint`, `LayoutSize` and `LayoutRect` are immutable values.
- `LayoutDocument` is an immutable ordered collection of `LayoutNode` values.
- Operations return new snapshots; node IDs are stable editor identities.
- `domainEntityId` is a separate optional reference. Duplicating a visual node
  creates a new editor ID and clears the domain reference by default.
- Component kinds and extension properties remain open/opaque to core.
- `LayoutDocumentHistory` provides local snapshot undo/redo, not durable audit,
  server concurrency control or collaboration.

## Persistence compatibility

`LegacyLayoutCodec` preserves raw legacy layout objects and the known
`kaysir.layout.export` wrapper at schema version 1, including unknown fields.
`LegacyLayoutView` exposes common metadata without changing the raw payload.

`CanonicalLayoutCodec` reads and writes the new
`alhambra.layout.document` schema v1. It round-trips ordered nodes, editor
labels/groups, visibility/locking, geometry, optional domain references and
opaque JSON extension properties. It omits local revision counters, selection,
viewport, gesture drafts and history.

Canonical v1 is a new format; it does not automatically migrate legacy POS
payloads. Hosts must obtain real consumer exports and add migration/round-trip
characterization before switching production persistence.

## Asset metadata and portable packages

`LayoutAssetReference` and `LayoutAssetManifest` define stable asset metadata
using `alhambra.layout.assets` schema v1. References contain an asset ID, open
kind, MIME type, display filename, byte length and optional SHA-256/pixel
dimensions. They never contain bytes, URLs, local paths or storage credentials.

`LayoutPortablePackage` combines a canonical document, asset manifest,
explicit node-to-asset usage index and binary payloads keyed by stable asset ID.
Its JSON index is separate from binary bytes, so hosts can wrap it in ZIP,
streaming or platform-specific containers. The core package validates identity,
exact manifest/byte membership, known node/asset references, duplicate usages,
unreferenced assets, byte lengths and optional SHA-256 digests.

The host supplies the SHA-256 function to `validateIntegrity`; core does not
select a crypto package or use platform APIs. The usage index is explicit:
core does not inspect extension-owned node properties or assume a universal
`assetId` convention.

This milestone is an in-memory package/index contract, not a ZIP archive or
file-picker implementation. Import staging must validate the package before
the host performs any durable activation.

## Host responsibilities

Hosts own upload/download, MIME sniffing, malware scanning, file limits,
tenant/user authorization, storage, signed URLs, offline cache, retries,
retention, garbage collection, archive/container I/O and atomic activation.
Never put credentials, signed URLs or absolute paths in layout core.

No existing POS, Dashboard or Restaurant consumer is migrated. Production
compatibility still requires real saved-layout exports and round-trip
comparisons against the legacy serializers.
