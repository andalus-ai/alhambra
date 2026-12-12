import 'cell_span.dart';
import 'table_column.dart';
import 'table_style.dart';

/// A node in the header tree.
///
/// * A **leaf** node (`column != null`, `children` empty) maps 1:1 to a
///   [TableColumnConfig] and is a real data column.
/// * A **group** node (`children` non-empty) is a purely visual grouping
///   header (e.g. "Contact Info" spanning "Email" + "Phone").
///
/// Spans are *not* set by hand: [computeLayout] walks the tree once and
/// derives colSpan (= number of leaf descendants) and rowSpan
/// (= remaining depth for leaves that terminate early) automatically —
/// this is what makes arbitrarily deep grouped headers configurable
/// without the caller doing manual grid math.
class HeaderNode {
  final String id;
  final String label;
  final TableColumnConfig? column; // non-null only for leaves
  final List<HeaderNode> children;
  final CellStyle? style;

  HeaderNode.leaf(TableColumnConfig column)
      : id = column.key,
        label = column.label,
        column = column,
        children = const [],
        style = column.headerStyle;

  HeaderNode.group(this.label, {required this.children, this.style})
      : id = 'group_${label}_${children.map((c) => c.id).join('_')}',
        column = null;

  bool get isLeaf => children.isEmpty;

  List<TableColumnConfig> get leafColumns {
    if (isLeaf) return [column!];
    return children.expand((c) => c.leafColumns).toList(growable: false);
  }

  /// Returns a pruned copy of this subtree containing only leaves whose
  /// key is in [keys], or null if none of this subtree's leaves match.
  /// Used to split a single grouped-header tree into independent
  /// left/scrollable/right regions when column pinning is enabled —
  /// group nodes are preserved wherever at least one child still matches,
  /// so a "Contact Info" group still renders correctly even if only its
  /// "Email" leaf ends up pinned and "Phone" stays scrollable.
  HeaderNode? filterLeaves(Set<String> keys) {
    if (isLeaf) {
      return keys.contains(column!.key) ? this : null;
    }
    final kept = <HeaderNode>[];
    for (final child in children) {
      final filtered = child.filterLeaves(keys);
      if (filtered != null) kept.add(filtered);
    }
    if (kept.isEmpty) return null;
    return HeaderNode.group(label, children: kept, style: style);
  }
}

/// A fully resolved header cell ready for grid placement.
class ResolvedHeaderCell {
  final HeaderNode node;
  final int col; // leaf-column index where this cell starts
  final int row; // header row (depth) where this cell starts
  final CellSpan span;
  ResolvedHeaderCell(this.node, this.col, this.row, this.span);
}

class HeaderLayout {
  final int depth; // number of header rows
  final int leafCount; // number of data columns
  final List<ResolvedHeaderCell> cells;
  const HeaderLayout(this.depth, this.leafCount, this.cells);
}

/// Computes the render-ready header grid from a list of top-level
/// [HeaderNode]s (mix of leaves and groups).
///
/// [forcedDepth], when provided, overrides the locally-computed depth.
/// This matters when a pinned-column region's filtered header subtree is
/// shallower than the full table's header (e.g. no groups in the pinned
/// slice) — passing the *full* table's depth keeps header row heights
/// aligned across the left/scrollable/right regions.
HeaderLayout computeHeaderLayout(List<HeaderNode> roots, {int? forcedDepth}) {
  final depth = forcedDepth ?? _maxDepth(roots);
  final cells = <ResolvedHeaderCell>[];
  var colCursor = 0;
  for (final root in roots) {
    colCursor = _place(root, 0, colCursor, depth, cells);
  }
  return HeaderLayout(depth, colCursor, cells);
}

int _maxDepth(List<HeaderNode> nodes) {
  var d = 1;
  for (final n in nodes) {
    if (!n.isLeaf) {
      d = d > 1 + _maxDepth(n.children) ? d : 1 + _maxDepth(n.children);
    }
  }
  return d;
}

int _place(HeaderNode node, int row, int col, int totalDepth, List<ResolvedHeaderCell> out) {
  if (node.isLeaf) {
    final rowSpan = totalDepth - row;
    out.add(ResolvedHeaderCell(node, col, row, CellSpan(colSpan: 1, rowSpan: rowSpan)));
    return col + 1;
  }
  final startCol = col;
  var cursor = col;
  for (final child in node.children) {
    cursor = _place(child, row + 1, cursor, totalDepth, out);
  }
  out.add(ResolvedHeaderCell(node, startCol, row, CellSpan(colSpan: cursor - startCol, rowSpan: 1)));
  return cursor;
}
