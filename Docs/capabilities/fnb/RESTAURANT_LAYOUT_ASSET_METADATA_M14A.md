# Restaurant layout asset metadata M14a

**Status:** implementation in draft PR. This milestone adds a generic asset
identity/metadata contract to `alhambra_layout_core`; it does not implement
binary storage, upload UI or Restaurant asset placement migration.

## Ownership

- `alhambra_layout_core` owns domain-neutral immutable asset references and
  descriptive metadata.
- POS, Dashboard, Restaurant and future layout consumers own their typed
  document semantics and may reference the shared asset contract.
- The host owns trusted tenant/workspace/principal scope, authorization,
  ingestion, binary storage, quotas, scanning, retention and delivery.
- Storage-provider keys, signed URLs and local temporary paths are never
  canonical asset identity.

## Contract

`LayoutAssetReference` is the stable pair `assetId + version`. A new
immutable version is created when content changes; existing references must
continue resolving to their original version while retained.

`LayoutAssetMetadata` includes:

- Asset kind and MIME type.
- Declared byte length and SHA-256 digest.
- Optional intrinsic width/height.
- System, workspace or personal owner scope and owner ID where applicable.
- Optional display name/description.
- License identifier, attribution and terms URI.
- Provenance source, creator, source URI and acquisition timestamp.
- Named derived variants with independent MIME type, dimensions, size and
  SHA-256.
- Creation/update timestamps.

The strict JSON codec rejects unknown enum values, malformed references,
invalid digest/dimensions, negative byte lengths, duplicate variant IDs and
invalid owner-scope combinations.

## Security and trust boundaries

Metadata is descriptive and is not proof of authorization or byte safety.
The host ingestion pipeline must:

1. Derive owner scope from authenticated host context; never trust imported
   owner IDs as authority.
2. Enforce file count, per-file and aggregate byte limits before buffering.
3. Inspect file signatures and decode content with hardened parsers; do not
   trust filename extensions or client MIME declarations.
4. Apply decompression/pixel/dimension limits and reject malformed or
   oversized payloads.
5. Scan or sanitize active content as appropriate. SVG must be sanitized or
   rasterized in a controlled pipeline before preview/rendering.
6. Compute SHA-256 from the accepted bytes and compare declared metadata.
7. Store content under opaque host-managed identifiers and authorize every
   read/derivative request.
8. Preserve license/provenance and apply retention/deletion policy without
   breaking retained published layout revisions.

Do not fetch `sourceUri` or `termsUri` automatically. They are informational
references and require host policy if opened or resolved.

## Compatibility and migration

M14a does not change Restaurant spatial schema v1 or reinterpret its existing
optional `assetId` string. It also does not change legacy POS or Dashboard
serialized formats. A later migration must inventory real consumers and saved
documents, introduce additive reference fields/adapters, provide round-trip
fixtures and preserve old IDs during a deprecation window.

## Verification

Tests cover metadata round-trip, versioned identity, owner-scope requirements,
digest/dimension validation, unknown enum rejection and malformed variants.

Run:

- `dart test test/layout_asset_metadata_test.dart` from
  `modules/tools/layout_core`
- `dart analyze`
- `dart format --output=none --set-exit-if-changed lib test`

Tests have been authored but are not claimed as passing until CI executes.
