import 'package:alhambra_layout_core/layout_core.dart';

/// Alignment edge/axis used by editor arrange commands.
enum LayoutAlignmentCommand {
  left,
  horizontalCenter,
  right,
  top,
  verticalCenter,
  bottom,
}

/// Axis along which selected nodes are distributed with equal edge gaps.
enum LayoutDistributionAxis { horizontal, vertical }

/// Minimum resulting size enforced for every node during group resize.
final class LayoutGroupResizeConstraints {
  const LayoutGroupResizeConstraints({
    this.minNodeWidth = 1,
    this.minNodeHeight = 1,
  });

  final double minNodeWidth;
  final double minNodeHeight;

  void validate() {
    if (!minNodeWidth.isFinite ||
        !minNodeHeight.isFinite ||
        minNodeWidth <= 0 ||
        minNodeHeight <= 0) {
      throw ArgumentError('Group resize minimum dimensions must be finite and positive.');
    }
  }
}

/// Pure document operations for multi-selection arrange and resize commands.
///
/// Every successful command returns one new document revision, regardless of
/// the number of selected nodes. No domain entity or operational state changes.
final class LayoutArrange {
  const LayoutArrange._();

  /// Aligns selected nodes to the corresponding outer edge or shared center.
  ///
  /// Nodes are not resized. Fewer than two matching nodes is a no-op.
  static LayoutDocument align(
    LayoutDocument document,
    Iterable<String> nodeIds,
    LayoutAlignmentCommand command,
  ) {
    final nodes = _selectedNodes(document, nodeIds);
    if (nodes.length < 2) return document;
    final bounds = _bounds(nodes);
    final replacements = <String, LayoutNode>{};
    for (final node in nodes) {
      final rect = node.geometry;
      final left = switch (command) {
        LayoutAlignmentCommand.left => bounds.left,
        LayoutAlignmentCommand.horizontalCenter =>
          bounds.left + (bounds.width - rect.width) / 2,
        LayoutAlignmentCommand.right => bounds.right - rect.width,
        _ => rect.left,
      };
      final top = switch (command) {
        LayoutAlignmentCommand.top => bounds.top,
        LayoutAlignmentCommand.verticalCenter =>
          bounds.top + (bounds.height - rect.height) / 2,
        LayoutAlignmentCommand.bottom => bounds.bottom - rect.height,
        _ => rect.top,
      };
      replacements[node.id] = node.copyWith(
        geometry: LayoutRect(
          left: left,
          top: top,
          width: rect.width,
          height: rect.height,
        ).validated(),
      );
    }
    return _replace(document, replacements);
  }

  /// Distributes selected nodes using equal gaps between their outer edges.
  ///
  /// The first and last nodes in spatial order remain fixed. Node dimensions
  /// are preserved; at least three nodes are required.
  static LayoutDocument distribute(
    LayoutDocument document,
    Iterable<String> nodeIds,
    LayoutDistributionAxis axis,
  ) {
    final nodes = _selectedNodes(document, nodeIds);
    if (nodes.length < 3) return document;
    final ordered = [...nodes]..sort((a, b) {
        final aStart = axis == LayoutDistributionAxis.horizontal
            ? a.geometry.left
            : a.geometry.top;
        final bStart = axis == LayoutDistributionAxis.horizontal
            ? b.geometry.left
            : b.geometry.top;
        final byStart = aStart.compareTo(bStart);
        return byStart != 0 ? byStart : a.id.compareTo(b.id);
      });
    final start = _axisStart(ordered.first.geometry, axis);
    final end = _axisEnd(ordered.last.geometry, axis);
    final occupied = ordered.fold<double>(
      0,
      (sum, node) => sum + _axisExtent(node.geometry, axis),
    );
    final gap = (end - start - occupied) / (ordered.length - 1);
    if (!gap.isFinite || gap < 0) {
      throw ArgumentError('Selected nodes overlap beyond the available distribution span.');
    }

    final replacements = <String, LayoutNode>{};
    var cursor = start;
    for (var index = 0; index < ordered.length; index++) {
      final node = ordered[index];
      final rect = node.geometry;
      final nextRect = axis == LayoutDistributionAxis.horizontal
          ? LayoutRect(
              left: cursor,
              top: rect.top,
              width: rect.width,
              height: rect.height,
            )
          : LayoutRect(
              left: rect.left,
              top: cursor,
              width: rect.width,
              height: rect.height,
            );
      replacements[node.id] = node.copyWith(geometry: nextRect.validated());
      cursor += _axisExtent(rect, axis) + gap;
    }
    return _replace(document, replacements);
  }

  /// Resizes a selected group by mapping its original bounds to [targetBounds].
  ///
  /// Each node's position and size are transformed by the same axis scales.
  /// The transform is anchored to the group's original top-left bounds; hosts
  /// can choose any fixed opposite corner by constructing targetBounds from
  /// their active group handle. A command is atomic and increments once.
  static LayoutDocument resizeGroup(
    LayoutDocument document,
    Iterable<String> nodeIds,
    LayoutRect targetBounds, {
    LayoutGroupResizeConstraints constraints =
        const LayoutGroupResizeConstraints(),
  }) {
    targetBounds.validated();
    constraints.validate();
    if (targetBounds.width <= 0 || targetBounds.height <= 0) {
      throw ArgumentError('Target group bounds must have positive dimensions.');
    }
    final nodes = _selectedNodes(document, nodeIds);
    if (nodes.isEmpty) return document;
    final source = _bounds(nodes);
    if (source.width <= 0 || source.height <= 0) {
      throw ArgumentError('Cannot resize a group with zero-width or zero-height bounds.');
    }
    final scaleX = targetBounds.width / source.width;
    final scaleY = targetBounds.height / source.height;
    if (!scaleX.isFinite || !scaleY.isFinite || scaleX <= 0 || scaleY <= 0) {
      throw ArgumentError('Group resize scales must be finite and positive.');
    }

    final replacements = <String, LayoutNode>{};
    for (final node in nodes) {
      final rect = node.geometry;
      final width = rect.width * scaleX;
      final height = rect.height * scaleY;
      if (width < constraints.minNodeWidth ||
          height < constraints.minNodeHeight) {
        throw ArgumentError('Group resize would violate a node minimum size.');
      }
      final next = LayoutRect(
        left: targetBounds.left + (rect.left - source.left) * scaleX,
        top: targetBounds.top + (rect.top - source.top) * scaleY,
        width: width,
        height: height,
      ).validated();
      replacements[node.id] = node.copyWith(geometry: next);
    }
    return _replace(document, replacements);
  }
}

List<LayoutNode> _selectedNodes(
  LayoutDocument document,
  Iterable<String> nodeIds,
) {
  final ids = nodeIds.toSet();
  return document.nodes.where((node) => ids.contains(node.id)).toList();
}

LayoutRect _bounds(List<LayoutNode> nodes) {
  final left = nodes.map((node) => node.geometry.left).reduce(_min);
  final top = nodes.map((node) => node.geometry.top).reduce(math.min);
  final right = nodes.map((node) => node.geometry.right).reduce(_max);
  final bottom = nodes.map((node) => node.geometry.bottom).reduce(math.max);
  return LayoutRect(
    left: left,
    top: top,
    width: right - left,
    height: bottom - top,
  );
}

LayoutDocument _replace(
  LayoutDocument document,
  Map<String, LayoutNode> replacements,
) {
  if (replacements.isEmpty) return document;
  var changed = false;
  final next = document.nodes.map((node) {
    final replacement = replacements[node.id];
    if (replacement == null || replacement.geometry == node.geometry) {
      return node;
    }
    changed = true;
    return replacement;
  }).toList(growable: false);
  if (!changed) return document;
  return LayoutDocument(
    id: document.id,
    revision: document.revision + 1,
    nodes: next,
  );
}

double _axisStart(LayoutRect rect, LayoutDistributionAxis axis) =>
    axis == LayoutDistributionAxis.horizontal ? rect.left : rect.top;

double _axisEnd(LayoutRect rect, LayoutDistributionAxis axis) =>
    axis == LayoutDistributionAxis.horizontal ? rect.right : rect.bottom;

double _axisExtent(LayoutRect rect, LayoutDistributionAxis axis) =>
    axis == LayoutDistributionAxis.horizontal ? rect.width : rect.height;

double _min(double a, double b) => a < b ? a : b;
double _max(double a, double b) => a > b ? a : b;
