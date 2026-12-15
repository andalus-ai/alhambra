import 'package:alhambra_layout_core/layout_core.dart';

/// Immutable selection state scoped to one editor session.
final class EditorSelection {
  EditorSelection(Iterable<String> nodeIds)
      : nodeIds = List.unmodifiable(_uniqueNonBlank(nodeIds));

  factory EditorSelection.empty() => EditorSelection(const []);

  final List<String> nodeIds;

  bool get isEmpty => nodeIds.isEmpty;
  bool get isMultiple => nodeIds.length > 1;
  bool contains(String nodeId) => nodeIds.contains(nodeId);

  EditorSelection selectOnly(String nodeId) => EditorSelection([nodeId]);

  EditorSelection toggle(String nodeId) {
    if (contains(nodeId)) {
      return EditorSelection(nodeIds.where((id) => id != nodeId));
    }
    return EditorSelection([...nodeIds, nodeId]);
  }

  EditorSelection clear() => EditorSelection.empty();

  LayoutRect? boundsIn(LayoutDocument document) {
    final selected = document.nodes.where((node) => contains(node.id)).toList();
    if (selected.isEmpty) return null;
    final left = selected.map((node) => node.geometry.left).reduce(_min);
    final top = selected.map((node) => node.geometry.top).reduce(_min);
    final right = selected.map((node) => node.geometry.right).reduce(_max);
    final bottom = selected.map((node) => node.geometry.bottom).reduce(_max);
    return LayoutRect(
      left: left,
      top: top,
      width: right - left,
      height: bottom - top,
    );
  }
}

List<String> _uniqueNonBlank(Iterable<String> ids) {
  final result = <String>[];
  final seen = <String>{};
  for (final id in ids) {
    if (id.trim().isEmpty) throw ArgumentError.value(id, 'nodeIds');
    if (seen.add(id)) result.add(id);
  }
  return result;
}

double _min(double a, double b) => a < b ? a : b;
double _max(double a, double b) => a > b ? a : b;
