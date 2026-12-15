# Alhambra Layout Core

Pure-Dart primitives shared by layout-capable modules.

## Scope

The package provides framework-neutral geometry values, a preservation-oriented
legacy JSON codec and a read-only semantic compatibility view. It has no
Flutter, Riverpod, POS, Dashboard, F&B or Restaurant dependency.

## Geometry

- `LayoutPoint`, `LayoutSize` and `LayoutRect` are immutable values.
- Call `validated()` at trust boundaries to reject non-finite coordinates and
  negative dimensions.
- Zero-sized dimensions are allowed.

## Legacy JSON codec

`LegacyLayoutCodec` reads raw legacy layout objects and the known
`kaysir.layout.export` wrapper at schema version 1. It preserves unknown root
fields, component type keys and extension-owned nested values. Encoding retains
the original payload shape. Unknown schemas remain opaque; unsupported
versions of the known wrapper fail explicitly.

## Semantic compatibility view

`LegacyLayoutView.fromDocument(document)` exposes common envelope metadata and
read-only component projections. `LegacyComponentView.geometry` is available
only when x, y, width and height are finite numbers and dimensions are
non-negative. Missing or malformed fields produce diagnostics; no defaults are
invented and raw values remain available through defensive copies.

The view is not a replacement for legacy models or domain validation. The
original `LegacyLayoutDocument` remains the source of truth for re-encoding.

## Compatibility limits

No consumer migration is included. Production compatibility still requires
real saved-layout exports from the legacy applications and round-trip
comparisons against their actual serializers. Flutter presentation values,
domain entity identity, physical Restaurant constraints and live operational
state remain outside this shared package.
