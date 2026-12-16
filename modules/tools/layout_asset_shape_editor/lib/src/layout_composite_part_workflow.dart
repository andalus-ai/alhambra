import 'package:alhambra_layout_core/layout_core.dart';
import 'layout_composite_shape_editing.dart';

/// Ephemeral selection of part positions in one immutable composite revision.
///
/// Indices are deliberately scoped to the exact [definition] instance. Any
/// operation that changes draw order must reconcile or clear this selection.
final class LayoutCompositePartSelection {
  LayoutCompositePartSelection._(this.indices, this.definitionIdentity);

  factory LayoutCompositePartSelection.empty(
    LayoutCompositeShapeDefinition definition,
  ) => LayoutCompositePartSelection._(const <int>{}, definition);

  factory LayoutCompositePartSelection.single(
    LayoutCompositeShapeDefinition definition,
    int index,
  ) => LayoutCompositePartSelection._(<int>{index}, definition)..validate(definition);

  final Set<int> indices;
  final LayoutCompositeShapeDefinition definitionIdentity;

  bool get isEmpty => indices.isEmpty;
  bool get isNotEmpty => indices.isNotEmpty;
  int get length => indices.length;

  LayoutCompositePartSelection validate(
    LayoutCompositeShapeDefinition definition,
  ) {
    definition.validated();
    if (!identical(definitionIdentity, definition)) {
      throw StateError('Part selection belongs to a different definition revision.');
    }
    for (final index in indices) {
      if (index < 0 || index >= definition.parts.length) {
        throw RangeError.index(index, definition.parts, 'selectedPart');
      }
    }
    return this;
  }

  LayoutCompositePartSelection toggle(
    LayoutCompositeShapeDefinition definition,
    int index,
  ) {
    validate(definition);
    if (index < 0 || index >= definition.parts.length) {
      throw RangeError.index(index, definition.parts, 'index');
    }
    final next = {...indices};
    if (!next.add(index)) next.remove(index);
    return LayoutCompositePartSelection._(Set.unmodifiable(next), definition);
  }

  LayoutCompositePartSelection selectAll(
    LayoutCompositeShapeDefinition definition,
  ) {
    validate(definition);
    return LayoutCompositePartSelection._(
      Set.unmodifiable(List<int>.generate(definition.parts.length, (i) => i).toSet()),
      definition,
    );
  }

  LayoutCompositePartSelection clear(
    LayoutCompositeShapeDefinition definition,
  ) => LayoutCompositePartSelection.empty(definition);
}

/// Immutable, in-memory clipboard payload. It contains references only; asset
/// bytes, permissions and catalog resolution remain host responsibilities.
final class LayoutCompositePartClipboard {
  LayoutCompositePartClipboard(Iterable<LayoutShapePart> parts)
      : parts = List.unmodifiable(parts) {
    if (this.parts.isEmpty) {
      throw ArgumentError('Clipboard must contain at least one part.');
    }
    for (final part in this.parts) {
      part.validate();
    }
  }

  final List<LayoutShapePart> parts;
}

/// Multi-part editing and keyboard command primitives.
abstract final class LayoutCompositePartWorkflow {
  static LayoutCompositeShapeDefinition moveSelected(
    LayoutCompositeShapeDefinition source,
    LayoutCompositePartSelection selection, {
    required double dx,
    required double dy,
  }) {
    selection.validate(source);
    if (!dx.isFinite || !dy.isFinite) {
      throw ArgumentError('Movement must be finite.');
    }
    var result = source;
    for (final index in selection.indices.toList()..sort()) {
      final part = result.parts[index];
      result = LayoutCompositeShapeEditing.updatePart(
        result,
        partIndex: index,
        left: part.left + dx,
        top: part.top + dy,
      );
    }
    return result;
  }

  static LayoutCompositeShapeDefinition rotateSelected(
    LayoutCompositeShapeDefinition source,
    LayoutCompositePartSelection selection, {
    required double deltaDegrees,
  }) {
    selection.validate(source);
    if (!deltaDegrees.isFinite) {
      throw ArgumentError.value(deltaDegrees, 'deltaDegrees');
    }
    var result = source;
    for (final index in selection.indices.toList()..sort()) {
      final part = result.parts[index];
      result = LayoutCompositeShapeEditing.rotatePart(
        result,
        partIndex: index,
        rotationDegrees: part.rotationDegrees + deltaDegrees,
      );
    }
    return result;
  }

  static LayoutCompositePartClipboard copy(
    LayoutCompositeShapeDefinition source,
    LayoutCompositePartSelection selection,
  ) {
    selection.validate(source);
    if (selection.isEmpty) {
      throw StateError('Select at least one part before copying.');
    }
    final ordered = selection.indices.toList()..sort();
    return LayoutCompositePartClipboard(
      ordered.map((index) => source.parts[index]),
    );
  }

  static LayoutCompositeShapeDefinition paste(
    LayoutCompositeShapeDefinition source,
    LayoutCompositePartClipboard clipboard, {
    double offset = 0.025,
  }) {
    source.validated();
    if (!offset.isFinite || offset < 0) {
      throw ArgumentError.value(offset, 'offset');
    }
    var result = source;
    for (final part in clipboard.parts) {
      result = LayoutCompositeShapeEditing.addPart(
        result,
        LayoutShapePart(
          shape: part.shape,
          left: part.left + offset,
          top: part.top + offset,
          width: part.width,
          height: part.height,
          rotationDegrees: part.rotationDegrees,
        ),
      );
    }
    return result;
  }

  static LayoutCompositeShapeDefinition deleteSelected(
    LayoutCompositeShapeDefinition source,
    LayoutCompositePartSelection selection,
  ) {
    selection.validate(source);
    if (selection.isEmpty) {
      throw StateError('Select at least one part before deleting.');
    }
    if (selection.length >= source.parts.length) {
      throw StateError('A composite must retain at least one part.');
    }
    final retained = [
      for (var index = 0; index < source.parts.length; index++)
        if (!selection.indices.contains(index)) source.parts[index],
    ];
    return LayoutCompositeShapeDefinition(
      reference: source.reference,
      displayName: source.displayName,
      description: source.description,
      parts: retained,
    ).validated();
  }
}

/// Platform-neutral key intent. The host maps physical keys and modifier keys
/// to these commands; this package does not own focus or keyboard routing.
enum LayoutCompositePartKeyCommand {
  nudgeLeft,
  nudgeRight,
  nudgeUp,
  nudgeDown,
  rotateCounterClockwise,
  rotateClockwise,
}

abstract final class LayoutCompositePartKeyboard {
  static LayoutCompositeShapeDefinition apply(
    LayoutCompositeShapeDefinition source,
    LayoutCompositePartSelection selection,
    LayoutCompositePartKeyCommand command, {
    double nudge = 0.005,
    double rotationStepDegrees = 1,
    bool fine = false,
  }) {
    if (!nudge.isFinite || nudge <= 0 ||
        !rotationStepDegrees.isFinite || rotationStepDegrees <= 0) {
      throw ArgumentError('Keyboard increments must be finite and positive.');
    }
    final scale = fine ? 0.2 : 1.0;
    return switch (command) {
      LayoutCompositePartKeyCommand.nudgeLeft =>
        LayoutCompositePartWorkflow.moveSelected(source, selection, dx: -nudge * scale, dy: 0),
      LayoutCompositePartKeyCommand.nudgeRight =>
        LayoutCompositePartWorkflow.moveSelected(source, selection, dx: nudge * scale, dy: 0),
      LayoutCompositePartKeyCommand.nudgeUp =>
        LayoutCompositePartWorkflow.moveSelected(source, selection, dx: 0, dy: -nudge * scale),
      LayoutCompositePartKeyCommand.nudgeDown =>
        LayoutCompositePartWorkflow.moveSelected(source, selection, dx: 0, dy: nudge * scale),
      LayoutCompositePartKeyCommand.rotateCounterClockwise =>
        LayoutCompositePartWorkflow.rotateSelected(source, selection, deltaDegrees: -rotationStepDegrees * scale),
      LayoutCompositePartKeyCommand.rotateClockwise =>
        LayoutCompositePartWorkflow.rotateSelected(source, selection, deltaDegrees: rotationStepDegrees * scale),
    };
  }
}
