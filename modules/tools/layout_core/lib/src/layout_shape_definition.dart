import 'layout_asset_metadata.dart';

/// Geometry-neutral vector path commands in a normalized 0..1 coordinate space.
enum LayoutPathOperation { moveTo, lineTo, quadraticTo, cubicTo, close }

class LayoutPathCommand {
  const LayoutPathCommand({
    required this.operation,
    this.x1,
    this.y1,
    this.x2,
    this.y2,
    this.x3,
    this.y3,
  });

  final LayoutPathOperation operation;
  final double? x1, y1, x2, y2, x3, y3;

  void validate() {
    final coordinates = [x1, y1, x2, y2, x3, y3];
    final requiredCount = switch (operation) {
      LayoutPathOperation.moveTo || LayoutPathOperation.lineTo => 2,
      LayoutPathOperation.quadraticTo => 4,
      LayoutPathOperation.cubicTo => 6,
      LayoutPathOperation.close => 0,
    };
    for (var index = 0; index < coordinates.length; index++) {
      final value = coordinates[index];
      if (index < requiredCount) {
        if (value == null || !value.isFinite || value < 0 || value > 1) {
          throw ArgumentError('Path coordinates must be finite and normalized to 0..1.');
        }
      } else if (value != null) {
        throw ArgumentError('Path command has unexpected coordinates.');
      }
    }
  }
}

/// A reusable, immutable vector shape. It contains no Flutter Path or widget.
class LayoutShapeDefinition {
  LayoutShapeDefinition({
    required this.reference,
    required this.displayName,
    required Iterable<LayoutPathCommand> commands,
    this.description,
  }) : commands = List.unmodifiable(commands);

  final LayoutAssetReference reference;
  final String displayName;
  final String? description;
  final List<LayoutPathCommand> commands;

  LayoutShapeDefinition validated() {
    reference.validate();
    if (displayName.trim().isEmpty || commands.isEmpty ||
        commands.first.operation != LayoutPathOperation.moveTo) {
      throw ArgumentError('A shape needs a name and a path beginning with moveTo.');
    }
    for (final command in commands) {
      command.validate();
    }
    return this;
  }
}

/// Places one shape inside a normalized parent template rectangle.
class LayoutShapePart {
  const LayoutShapePart({
    required this.shape,
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    this.rotationDegrees = 0,
  });

  final LayoutAssetReference shape;
  final double left, top, width, height;
  final double rotationDegrees;

  void validate() {
    shape.validate();
    if (![left, top, width, height, rotationDegrees].every((v) => v.isFinite) ||
        left < 0 || top < 0 || width <= 0 || height <= 0 ||
        left + width > 1 || top + height > 1) {
      throw ArgumentError('Shape part must fit within normalized template bounds.');
    }
  }
}

/// Reusable composite shape template. Parts reference versioned shape assets.
class LayoutCompositeShapeDefinition {
  LayoutCompositeShapeDefinition({
    required this.reference,
    required this.displayName,
    required Iterable<LayoutShapePart> parts,
    this.description,
  }) : parts = List.unmodifiable(parts);

  final LayoutAssetReference reference;
  final String displayName;
  final String? description;
  final List<LayoutShapePart> parts;

  LayoutCompositeShapeDefinition validated() {
    reference.validate();
    if (displayName.trim().isEmpty || parts.isEmpty) {
      throw ArgumentError('A composite shape needs a name and at least one part.');
    }
    for (final part in parts) {
      part.validate();
    }
    return this;
  }
}
