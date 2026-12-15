# Alhambra Layout Core

Pure-Dart primitives shared by layout-capable modules.

## Scope

The package provides framework-neutral point, size, and rectangle value
objects in logical layout units, plus a preservation-oriented reader/writer for
the existing legacy layout JSON formats. It has no Flutter, Riverpod, POS,
Dashboard, F&B, or Restaurant dependency.

## Geometry

- `LayoutPoint`, `LayoutSize`, and `LayoutRect` are immutable value objects.
- Call `validated()` at trust boundaries to reject non-finite coordinates and
  negative dimensions.
- Zero-sized rectangles and dimensions are allowed.

## Legacy compatibility codec

`LegacyLayoutCodec` reads either the raw legacy layout object or the known
`kaysir.layout.export` wrapper at schema version 1. It retains the original
root payload and nested layout map, including unknown root fields, unknown
component type keys, and extension-owned nested properties. Encoding writes the
same shape that was read; it does not normalize, rename, or silently drop data.

The codec deliberately does not map legacy component types to the old closed
POS enum. Unknown or newer known-wrapper schema versions fail explicitly rather
than being guessed or coerced. An unrecognized wrapper schema is retained as an
opaque raw object; callers should not assume it is a decoded export package.

## Compatibility limits

This is a lossless JSON-structure boundary, not yet a semantic adapter to
`ComponentData` or `LayoutState`. It does not apply legacy defaults, validate
domain rules, migrate schema versions, or merge editor runtime state. Full
compatibility still requires representative saved-layout fixtures and
round-trip comparisons against the actual legacy Flutter serializer.

Flutter presentation values (colors, borders, padding, shadows and radii)
remain outside this package. Domain entity identity and live operational state
also remain outside the shared geometry layer.
