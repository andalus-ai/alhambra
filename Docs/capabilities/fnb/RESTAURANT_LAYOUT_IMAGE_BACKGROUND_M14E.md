# Layout image and background contracts M14e

**Status:** implementation draft.

## Scope

M14e defines portable, framework-neutral presentation metadata for placed
images and canvas backgrounds. It builds on the M14 asset metadata/import
contracts and M14d host-resolved preview boundary. It does not yet change the
Flutter canvas renderer or add upload/storage services.

## Contracts

- `LayoutAssetVersionRef` identifies an immutable asset ID and version.
- `LayoutImagePlacement` stores image fit, normalized source crop, opacity,
  rotation, horizontal/vertical flips and export inclusion. Node geometry stays
  in generic `LayoutNode.geometry`.
- `LayoutCanvasBackground` supports solid color, linear gradient, grid/dot/
  diagonal pattern and image background variants.
- Colors are ARGB integers; no Flutter Color or UI dependency enters
  `layout_core`.
- The strict JSON codec validates variant requirements, finite values,
  normalized crop bounds, opacity, gradient stops and immutable asset identity.

## Persistence and compatibility

Image placement metadata is intended for an extension-owned image node kind
(e.g. `layout.image`) in opaque node properties. Background metadata is
intended for a host-owned document/floor extension envelope. This milestone
does not silently extend canonical document schema v1 or legacy POS/Dashboard
payloads. Hosts must validate every referenced asset against the portable
asset manifest and provide explicit node-to-asset usage entries.

## Rendering boundary

The canvas painter remains synchronous and side-effect free. A host must
resolve exact asset versions before painting and provide pre-resolved image
snapshots in a later renderer integration milestone. Do not put ImageProvider,
ui.Image, bytes, URLs, signed URLs or filesystem paths in layout documents.
Decoded-image disposal, cache invalidation and permission revocation remain
host/editor lifecycle responsibilities.

## Deferred

- Canvas image renderer, crop handles and transform gestures.
- Background rendering and calibration against a known measurement.
- Asset palette upload/import UX and host storage adapters.
- PDF/SVG/raster export implementation and package binary transport.
- Restaurant-specific floor background UI.

## Validation

Focused pure-Dart tests cover JSON round trips and invalid crop, opacity,
version and background variant inputs. Tests are authored; execute format,
analyze and test in CI or a Dart SDK environment before merge.
