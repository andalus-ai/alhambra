import 'package:alhambra_layout_core/layout_core.dart';
import 'package:alhambra_layout_shape/layout_asset_shape.dart';
import 'package:alhambra_layout_asset_shape_editor/layout_asset_shape_editor.dart';
import 'package:flutter_test/flutter_test.dart';

LayoutCompositeShapeDefinition fixture({double rotation = 0}) =>
    LayoutCompositeShapeDefinition(
      reference: const LayoutMetadataAssetReference(assetId: 'set', version: 1),
      displayName: 'Set',
      parts: [
        LayoutShapePart(
          partId: 'part-chair',
          shape: const LayoutMetadataAssetReference(assetId: 'chair', version: 4),
          left: 0.2,
          top: 0.2,
          width: 0.3,
          height: 0.3,
          rotationDegrees: rotation,
        ),
      ],
    );

void main() {
  const node = LayoutRect(left: 100, top: 50, width: 400, height: 200);

  test('moves selected part in normalized parent coordinates', () {
    final source = fixture();
    final gesture = LayoutCompositePartGesture(
      definition: source,
      partIndex: 0,
      nodeGeometry: node,
      handle: LayoutCompositePartHandle.move,
      startWorldPointer: const LayoutPoint(180, 110),
      snapDivisions: 20,
    );
    final draft = gesture.update(const LayoutPoint(220, 130));
    expect(draft.parts.single.left, closeTo(0.3, 1e-10));
    expect(draft.parts.single.top, closeTo(0.3, 1e-10));
    expect(draft.parts.single.shape.version, 4);
    expect(draft.parts.single.partId, 'part-chair');
    expect(gesture.finish(), same(draft));
    expect(() => gesture.update(const LayoutPoint(240, 140)), throwsStateError);
  });

  test('resizes from the opposite corner and keeps exact asset reference', () {
    final gesture = LayoutCompositePartGesture(
      definition: fixture(),
      partIndex: 0,
      nodeGeometry: node,
      handle: LayoutCompositePartHandle.bottomRight,
      startWorldPointer: const LayoutPoint(300, 150),
    );
    final draft = gesture.update(const LayoutPoint(340, 160));
    expect(draft.parts.single.left, 0.2);
    expect(draft.parts.single.top, 0.2);
    expect(draft.parts.single.width, closeTo(0.35, 1e-10));
    expect(draft.parts.single.height, closeTo(0.35, 1e-10));
    expect(draft.parts.single.shape.assetId, 'chair');
    expect(draft.parts.single.shape.version, 4);
    expect(draft.parts.single.partId, 'part-chair');
  });

  test('rotation changes only part rotation', () {
    final gesture = LayoutCompositePartGesture(
      definition: fixture(),
      partIndex: 0,
      nodeGeometry: node,
      handle: LayoutCompositePartHandle.rotate,
      startWorldPointer: const LayoutPoint(300, 120),
    );
    final draft = gesture.update(const LayoutPoint(280, 140));
    expect(draft.parts.single.rotationDegrees, isNot(0));
    expect(draft.parts.single.left, 0.2);
    expect(draft.parts.single.shape.version, 4);
    expect(draft.parts.single.partId, 'part-chair');
  });

  test('cancel closes gesture without changing source', () {
    final source = fixture();
    final gesture = LayoutCompositePartGesture(
      definition: source,
      partIndex: 0,
      nodeGeometry: node,
      handle: LayoutCompositePartHandle.move,
      startWorldPointer: const LayoutPoint(180, 110),
    );
    gesture.update(const LayoutPoint(200, 120));
    gesture.cancel();
    expect(source.parts.single.left, 0.2);
    expect(() => gesture.finish(), throwsStateError);
  });
}
