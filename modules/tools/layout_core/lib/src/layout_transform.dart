/// Persisted, domain-neutral presentation transform for a layout node.
///
/// Position and size remain in [LayoutNode.geometry]. This value stores the
/// rotation and normalized pivot needed to interpret that geometry as a
/// transformed rectangle. Angles are normalized to [0, 360).
final class LayoutTransform {
  const LayoutTransform({
    this.rotationDegrees = 0,
    this.pivotX = 0.5,
    this.pivotY = 0.5,
  }) : assert(rotationDegrees >= -360000 && rotationDegrees <= 360000),
       assert(pivotX >= 0 && pivotX <= 1),
       assert(pivotY >= 0 && pivotY <= 1);

  final double rotationDegrees;
  final double pivotX;
  final double pivotY;

  LayoutTransform validated() {
    if (!rotationDegrees.isFinite) {
      throw ArgumentError.value(rotationDegrees, 'rotationDegrees');
    }
    if (!pivotX.isFinite || pivotX < 0 || pivotX > 1) {
      throw ArgumentError.value(pivotX, 'pivotX');
    }
    if (!pivotY.isFinite || pivotY < 0 || pivotY > 1) {
      throw ArgumentError.value(pivotY, 'pivotY');
    }
    return this;
  }

  LayoutTransform copyWith({
    double? rotationDegrees,
    double? pivotX,
    double? pivotY,
  }) => LayoutTransform(
    rotationDegrees: rotationDegrees ?? this.rotationDegrees,
    pivotX: pivotX ?? this.pivotX,
    pivotY: pivotY ?? this.pivotY,
  );

  @override
  bool operator ==(Object other) =>
      other is LayoutTransform &&
      other.rotationDegrees == rotationDegrees &&
      other.pivotX == pivotX &&
      other.pivotY == pivotY;

  @override
  int get hashCode => Object.hash(rotationDegrees, pivotX, pivotY);
}
