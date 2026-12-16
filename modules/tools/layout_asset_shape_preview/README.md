# Alhambra Layout Asset Shape Preview

Optional pure-Dart raster preview renderer for the existing normalized path and
composite shape contracts. It reuses `layout_asset_shape` and the M24
processing lifecycle; it does not add Flutter canvas types to core.

## Rendering

- Supports move, line, quadratic, cubic and close path commands.
- Flattens curves into bounded line segments.
- Resolves composite parts by exact asset ID/version and applies normalized
  placement plus rotation.
- Produces bounded PNG previews with a neutral background and outline.
- Keeps preview generation deterministic and independent of interactive editor
  rendering.

## Host responsibilities

The host supplies exact-version source reads, a validated catalog snapshot
containing the root and every referenced shape version, hashing, rendition ID
allocation and atomic rendition publication. Run CPU-heavy rendering away
from latency-sensitive UI isolates and cap concurrency/output dimensions.

This is a thumbnail/preview renderer, not the interactive editor renderer.
It does not implement fills, stroke styles, text, gradients or physical
Restaurant geometry validation. The host may replace its visual style in a
separate renderer without changing the shape data contract.
