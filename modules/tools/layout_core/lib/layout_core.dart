/// Platform-neutral primitives shared by Alhambra layout extensions.
///
/// This package intentionally has no Flutter, Riverpod, or domain dependencies.
library;

export 'src/geometry/layout_point.dart';
export 'src/geometry/layout_rect.dart';
export 'src/geometry/layout_size.dart';
export 'src/assets/layout_asset_manifest.dart';
export 'src/assets/layout_asset_reference.dart';
export 'src/assets/layout_portable_package.dart';
export 'src/layout_document.dart';
export 'src/serialization/canonical_layout_codec.dart';
export 'src/serialization/legacy_layout_document.dart';
export 'src/serialization/legacy_layout_view.dart';

export 'src/layout_asset_metadata.dart';
export 'src/layout_asset_metadata_codec.dart';
export 'src/layout_asset_import_policy.dart';

export 'src/layout_shape_definition.dart';
export 'src/layout_image_presentation.dart';
export 'src/layout_transform.dart';
