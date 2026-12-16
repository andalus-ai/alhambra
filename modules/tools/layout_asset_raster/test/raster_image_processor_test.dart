import 'dart:typed_data';

import 'package:alhambra_layout_asset_processing/layout_asset_processing.dart';
import 'package:alhambra_layout_asset_raster/layout_asset_raster.dart';
import 'package:alhambra_layout_core/layout_core.dart';
import 'package:image/image.dart' as img;
import 'package:test/test.dart';

void main() {
  final source = LayoutAssetVersionRef(assetId: 'background', version: 2);
  final profile = LayoutAssetProcessingProfile(
    id: 'raster-v1',
    version: 1,
    purposes: {
      LayoutAssetProcessingPurpose.thumbnail,
      LayoutAssetProcessingPurpose.preview,
    },
    maxOutputBytes: 2 * 1024 * 1024,
    maxDimension: 2048,
  );

  Uint8List pngBytes() {
    final image = img.Image(width: 64, height: 32);
    img.fill(image, color: img.ColorRgb8(200, 100, 50));
    return Uint8List.fromList(img.encodePng(image));
  }

  test('creates PNG thumbnail and preview without upscaling', () async {
    final writes = <String, Uint8List>{};
    var nextId = 0;
    final processor = LayoutRasterImageProcessor(
      readSource: (_) async => pngBytes(),
      writeRendition: ({required renditionId, required bytes, required mimeType}) async {
        expect(mimeType, 'image/png');
        writes[renditionId] = bytes;
      },
      sha256: (_) async => '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      createRenditionId: () => 'rendition-${nextId++}',
      clock: () => DateTime.utc(2026),
    );
    final outputs = await processor.process(
      source: source,
      profile: profile,
      isCancellationRequested: () => false,
    );
    expect(outputs, hasLength(2));
    expect(outputs.map((r) => r.purpose), containsAll([
      LayoutAssetProcessingPurpose.thumbnail,
      LayoutAssetProcessingPurpose.preview,
    ]));
    expect(outputs.every((r) => r.mimeType == 'image/png'), isTrue);
    expect(outputs.every((r) => r.width == 64 && r.height == 32), isTrue);
    expect(writes.keys, hasLength(2));
  });

  test('rejects non-raster signatures before decoding', () async {
    final processor = LayoutRasterImageProcessor(
      readSource: (_) async => Uint8List.fromList([1, 2, 3, 4]),
      writeRendition: ({required renditionId, required bytes, required mimeType}) async {},
      sha256: (_) async => '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      createRenditionId: () => 'rendition',
    );
    await expectLater(
      processor.process(source: source, profile: profile, isCancellationRequested: () => false),
      throwsFormatException,
    );
  });

  test('enforces source byte limit', () async {
    final processor = LayoutRasterImageProcessor(
      readSource: (_) async => Uint8List(16),
      writeRendition: ({required renditionId, required bytes, required mimeType}) async {},
      sha256: (_) async => '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      createRenditionId: () => 'rendition',
      maxSourceBytes: 8,
    );
    await expectLater(
      processor.process(source: source, profile: profile, isCancellationRequested: () => false),
      throwsFormatException,
    );
  });

  test('honors cancellation before decoding', () async {
    final processor = LayoutRasterImageProcessor(
      readSource: (_) async => pngBytes(),
      writeRendition: ({required renditionId, required bytes, required mimeType}) async {},
      sha256: (_) async => '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      createRenditionId: () => 'rendition',
    );
    expect(await processor.process(
      source: source,
      profile: profile,
      isCancellationRequested: () => true,
    ), isEmpty);
  });
}
