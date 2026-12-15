# Layout image and vector import policy M14c

**Status:** implementation in draft PR, stacked on M14b (and M14a).

## Scope

M14c adds pure-Dart policy contracts for image/vector import and bounded preview
renditions. It deliberately does not add a platform decoder, SVG parser,
sanitizer, malware scanner, binary storage adapter or editor image painter.

## Supported input families

- PNG, JPEG and WebP raster assets.
- SVG vector assets only after a trusted host adapter has parsed and sanitized
  the source.

The import policy consumes an inspection produced by a trusted byte pipeline.
The declared filename extension and client-provided MIME type are not trusted.
The host must inspect file signatures, decode raster dimensions with bounded
memory/CPU, hash the original bytes and construct the inspection from those
verified facts.

## Resource and safety policy

LayoutAssetImportLimits provides configurable maximum file bytes, raster
dimension, raster pixel count and SVG bytes. Defaults are conservative starting
points, not universal platform limits; hosts should tighten them for mobile or
untrusted multi-tenant upload endpoints.

The policy rejects unsupported MIME types, empty/oversized files, missing or
invalid raster dimensions, excessive raster dimensions/pixel counts, SVG that
has not passed sanitization, SVG active content and external SVG references.

The pure-Dart policy is not itself a security boundary. The host remains
responsible for signature/content sniffing, SHA-256 verification,
decompression-bomb-safe decoding, CPU/memory/time budgets, SVG parsing and
sanitization, malware/content scanning, tenant/workspace authorization, quotas,
private storage, immutable versioning, retention and authorized delivery.

SVG sanitization must be performed by a maintained parser/sanitizer, not
regular-expression filtering. Do not fetch remote references during import.

## Dimensions and previews

Raster inspection records positive intrinsic width/height; the assessment
derives pixel count and aspect ratio. SVG intrinsic dimensions may be resolved
by the host's SVG parser and recorded in canonical asset metadata.

LayoutAssetPreviewSpec describes bounded thumbnail/editor-preview renditions,
output format, fit and quality. Presets are 160px thumbnail, 1024px editor
preview and 2048px high-density preview. A host preview worker must preserve
aspect ratio, enforce the same decoding limits, remove unnecessary metadata,
and register each result as a separately hashed immutable asset variant.

The asset metadata contract remains the canonical place for variant hashes,
MIME types, byte lengths and dimensions. No preview bytes or URLs are stored
inside layout documents.

## Editor integration and compatibility

This milestone prepares an asset library/editor host to request consistent
preview renditions. It does not yet render image nodes in the shared canvas.
The current LayoutEditorCanvas renderer registry is synchronous and receives
a canvas/node painter contract; asynchronous asset resolution, caching,
loading/error placeholders and image hit-testing require a separately designed
editor integration rather than hidden network access inside painters.

Existing Restaurant spatial schema v1, legacy POS/Dashboard formats and asset
ID strings are unchanged. A host may attach versioned asset references through
an additive document migration only after golden fixtures and consumer
compatibility are available.

## Verification

Focused tests cover supported MIME types, raster dimension/pixel limits,
sanitized-SVG requirements, and preview-spec validation.

Run from modules/tools/layout_core:
- dart test test/layout_asset_import_policy_test.dart
- dart analyze
- dart format --output=none --set-exit-if-changed lib test

Tests are authored but not claimed as passing until CI executes them.

## Follow-up: M14d preview presentation

M14d adds the Flutter LayoutAssetPreview widget and host-injected resolver for
asset palettes and inspector surfaces. It uses immutable asset version plus
rendition ID, supports loading/error states, and provides a bounded provider
future cache. This is not canvas image-node rendering; CustomPainter remains
synchronous and must never perform I/O. See
[asset preview integration M14d](RESTAURANT_LAYOUT_ASSET_PREVIEW_M14D.md).
