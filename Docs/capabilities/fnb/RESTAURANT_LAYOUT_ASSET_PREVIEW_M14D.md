# Layout asset preview integration M14d

**Status:** implementation in draft PR, stacked on M14c.

## Scope

M14d adds a Flutter presentation boundary for displaying immutable asset
renditions in editor sidebars, palettes and other supporting UI. It does not
add storage, upload, authorization policy, binary decoding or image nodes to
the synchronous CustomPainter canvas.

## Resolver boundary

LayoutAssetPreviewResolver is injected by the host. It receives a
LayoutAssetReference (asset ID plus immutable version) and a rendition ID,
then returns an ImageProvider or null. The resolver must enforce tenant and
workspace authorization and resolve the exact requested version. It must not
trust URLs or paths embedded in document properties.

The Flutter Image widget owns decoding and uses Flutter's image cache. The host
provider remains responsible for authenticated byte delivery, URL refresh,
network policy, content-type validation and storage. Never perform network
I/O from LayoutNodePainter or a CustomPainter.

## Cache lifecycle

CachingLayoutAssetPreviewResolver provides a bounded LRU cache for provider
resolution futures. Keys include asset ID, immutable version and variant ID;
different renditions and versions cannot alias. Null and failed resolutions are
not retained. Hosts can invalidate one version or clear the cache when the
authenticated workspace/user scope changes. The cache does not own or dispose
decoded ui.Image objects; Flutter's ImageCache owns decoded image lifecycle.

Hosts should scope a cache to the active authenticated session and clear it on
logout, tenant/workspace change or permission revocation. If access is revoked,
invalidate the relevant references immediately and ensure the provider itself
does not continue serving stale protected bytes.

## Preview widget

LayoutAssetPreview provides:
- asynchronous loading, unavailable/error and image states;
- configurable rendition ID, BoxFit, semantic label, background and corner
  radius;
- host-customizable loading and error builders;
- re-resolution when asset ID, immutable version, rendition or resolver
  changes.

Use thumbnail in dense asset palettes and editor-preview in inspector/detail
surfaces. Use high-density variants only where the display scale warrants it.
Parents should provide bounded layout constraints for predictable sizing.

## Deliberate canvas boundary

LayoutEditorCanvas currently paints synchronously through LayoutNodePainter.
This milestone intentionally does not place asynchronous asset resolution in
that callback. A future canvas-image milestone must design pre-resolved image
snapshots, invalidation, hit testing, crop/rotation, cache pressure, decode
errors and lifecycle before enabling image/background node rendering. Do not
block gestures or repaint by awaiting inside a painter.

Existing Restaurant spatial schema v1 and POS/Dashboard legacy asset formats
remain unchanged. No storage URL, local path or binary payload is written into
a layout document.

## Verification

Flutter widget tests cover resolved/error previews, immutable version changes,
cache deduplication, rendition separation, invalidation and bounded eviction.
Run from modules/tools/layout_editor:
- flutter test test/layout_asset_preview_test.dart
- flutter analyze
- dart format --output=none --set-exit-if-changed lib test

Tests are authored but not claimed as passing until CI executes them.