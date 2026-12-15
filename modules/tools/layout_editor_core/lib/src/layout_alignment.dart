import 'package:alhambra_layout_core/layout_core.dart';

import 'editor_selection.dart';

/// Orientation of an editor alignment guide.
enum LayoutAlignmentAxis { vertical, horizontal }

/// A transient guide in world coordinates; it is never persisted in a document.
final class LayoutAlignmentGuide {
  const LayoutAlignmentGuide({
    required this.axis,
    required this.position,
    required this.start,
    required this.end,
  });

  final LayoutAlignmentAxis axis;
  final double position;
  final double start;
  final double end;
}

/// Result of applying smart alignment snapping to a proposed group translation.
final class LayoutAlignmentResult {
  LayoutAlignmentResult({
    required this.delta,
    Iterable<LayoutAlignmentGuide> guides = const [],
  }) : guides = List.unmodifiable(guides);

  final LayoutPoint delta;
  final List<LayoutAlignmentGuide> guides;
}

/// Aligns the moving selection's left/center/right and top/center/bottom
/// features to unselected nodes, within a world-space threshold.
final class LayoutAlignmentSnapper {
  const LayoutAlignmentSnapper();

  LayoutAlignmentResult snapMove({
    required LayoutDocument document,
    required EditorSelection selection,
    required LayoutPoint proposedDelta,
    double threshold = 8,
  }) {
    proposedDelta.validated();
    if (!threshold.isFinite || threshold < 0) {
      throw ArgumentError.value(threshold, 'threshold');
    }
    final selectedBounds = selection.boundsIn(document);
    if (selectedBounds == null || threshold == 0) {
      return LayoutAlignmentResult(delta: proposedDelta);
    }
    final selectedIds = selection.nodeIds.toSet();
    final targets = document.nodes
        .where((node) => !selectedIds.contains(node.id))
        .map((node) => node.geometry)
        .toList(growable: false);

    final x = _bestAxisMatch(
      moving: [selectedBounds.left, selectedBounds.centerX, selectedBounds.right],
      targets: targets
          .expand((rect) => [rect.left, rect.centerX, rect.right])
          .toList(growable: false),
      threshold: threshold,
    );
    final y = _bestAxisMatch(
      moving: [selectedBounds.top, selectedBounds.centerY, selectedBounds.bottom],
      targets: targets
          .expand((rect) => [rect.top, rect.centerY, rect.bottom])
          .toList(growable: false),
      threshold: threshold,
    );

    final guides = <LayoutAlignmentGuide>[];
    if (x != null) {
      final top = targets.isEmpty
          ? selectedBounds.top
          : targets.map((value) => value).isEmpty
              ? selectedBounds.top
              : selectedBounds.top + proposedDelta.y;
      guides.add(LayoutAlignmentGuide(
        axis: LayoutAlignmentAxis.vertical,
        position: x.target,
        start: top,
        end: selectedBounds.bottom + proposedDelta.y,
      ));
    }
    if (y != null) {
      guides.add(LayoutAlignmentGuide(
        axis: LayoutAlignmentAxis.horizontal,
        position: y.target,
        start: selectedBounds.left + proposedDelta.x,
        end: selectedBounds.right + proposedDelta.x,
      ));
    }
    return LayoutAlignmentResult(
      delta: LayoutPoint(
        proposedDelta.x + (x?.correction ?? 0),
        proposedDelta.y + (y?.correction ?? 0),
      ),
      guides: guides,
    );
  }
}

({double correction, double target})? _bestAxisMatch({
  required List<double> moving,
  required List<double> targets,
  required double threshold,
}) {
  ({double correction, double target, double distance})? best;
  for (final movingValue in moving) {
    for (final targetValue in targets) {
      final correction = targetValue - movingValue;
      final distance = correction.abs();
      if (distance <= threshold &&
          (best == null || distance < best.distance)) {
        best = (
          correction: correction,
          target: targetValue,
          distance: distance,
        );
      }
    }
  }
  if (best == null) return null;
  return (correction: best.correction, target: best.target);
}
