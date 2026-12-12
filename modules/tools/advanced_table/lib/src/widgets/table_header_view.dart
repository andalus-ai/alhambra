import 'package:flutter/material.dart';
import '../controllers/advanced_table_controller.dart';
import '../models/header_node.dart';
import '../models/sort_filter.dart';
import '../models/table_column.dart';
import '../models/table_style.dart';
import 'resizable_handle.dart';
import 'spanned_grid.dart';

class TableHeaderView extends StatelessWidget {
  final AdvancedTableController controller;
  final AdvancedTableStyle style;

  /// When null, defaults to `controller.visibleHeaderRoots` /
  /// `controller.columns` — i.e. the whole table. Pinned-region rendering
  /// passes a filtered subset (e.g. `controller.leftPinnedHeaderRoots`)
  /// so the same widget renders each frozen slice.
  final List<HeaderNode>? headerRootsOverride;
  final List<TableColumnConfig>? columnsOverride;
  final int? forcedDepth;

  /// Renders a select-all checkbox gutter to the left of this region's
  /// columns. Only the leftmost rendered region (left-pinned region, or
  /// the whole table when no columns are pinned) should set this true.
  final bool showSelectionColumn;
  final double selectionColumnWidth;

  /// Enables long-press drag-and-drop reordering of top-level columns
  /// (a grouped header's children always move together with their
  /// group). Only supported in the unpinned, whole-table layout — pinned
  /// regions render filtered subtrees whose indices don't map cleanly
  /// back onto `controller.headerRoots`, so this is ignored whenever
  /// [headerRootsOverride] is set.
  final bool enableColumnReorder;

  const TableHeaderView({
    super.key,
    required this.controller,
    required this.style,
    this.headerRootsOverride,
    this.columnsOverride,
    this.forcedDepth,
    this.showSelectionColumn = false,
    this.selectionColumnWidth = 44,
    this.enableColumnReorder = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final roots = headerRootsOverride ?? controller.visibleHeaderRoots;
        final cols = columnsOverride ?? controller.columns;
        final layout = computeHeaderLayout(roots, forcedDepth: forcedDepth ?? controller.headerDepth);
        final columnWidths = cols.map((c) => controller.widthOf(c.key)).toList(growable: false);
        final rowHeights = List<double>.filled(layout.depth, style.headerRowHeight);

        // Row-0 cells appear in the same order as `roots` (each root
        // contributes exactly one row-0 cell, whether it's a leaf or a
        // group's own spanning summary cell) — so their position in this
        // filtered list is that root's index for reordering purposes.
        final canReorder = enableColumnReorder && headerRootsOverride == null;
        final row0Cells = layout.cells.where((c) => c.row == 0).toList(growable: false);

        final grid = SpannedGrid(
          columnWidths: columnWidths,
          rowHeights: rowHeights,
          cells: [
            for (final cell in layout.cells)
              GridCellSpec(
                col: cell.col,
                row: cell.row,
                span: cell.span,
                child: () {
                  final headerCell = _HeaderCell(
                    controller: controller,
                    style: style,
                    node: cell.node,
                  );
                  if (!canReorder || cell.row != 0) return headerCell;
                  final rootIndex = row0Cells.indexOf(cell);
                  return _ReorderableHeaderCell(
                    rootIndex: rootIndex,
                    controller: controller,
                    child: headerCell,
                  );
                }(),
              ),
          ],
        );

        if (!showSelectionColumn) return grid;

        final totalHeight = rowHeights.fold(0.0, (a, b) => a + b);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: selectionColumnWidth,
              height: totalHeight,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: style.headerCellStyle.background,
                  border: style.headerCellStyle.border?.toBorder(),
                ),
                child: Checkbox(
                  tristate: true,
                  value: controller.isAllVisibleSelected
                      ? true
                      : controller.hasPartialSelection
                          ? null
                          : false,
                  onChanged: (_) => controller.toggleSelectAllVisible(),
                ),
              ),
            ),
            grid,
          ],
        );
      },
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final AdvancedTableController controller;
  final AdvancedTableStyle style;
  final HeaderNode node;

  const _HeaderCell({required this.controller, required this.style, required this.node});

  @override
  Widget build(BuildContext context) {
    final resolved = CellStyle.resolve([style.headerCellStyle, node.style]);
    final col = node.column;
    final sortSpec = col == null ? null : _findSort(controller.sorts, col.key);

    Widget content = Padding(
      padding: resolved.padding ?? EdgeInsets.zero,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              node.label,
              style: resolved.textStyle,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (col?.sortable == true) ...[
            const SizedBox(width: 4),
            Icon(
              sortSpec == null
                  ? Icons.unfold_more
                  : sortSpec.direction == SortDirection.ascending
                      ? Icons.arrow_upward
                      : Icons.arrow_downward,
              size: 14,
              color: sortSpec == null ? Colors.grey : Theme.of(context).colorScheme.primary,
            ),
          ],
        ],
      ),
    );

    if (col?.sortable == true) {
      content = Semantics(
        button: true,
        label: sortSpec == null
            ? '${node.label} column, not sorted, activate to sort ascending'
            : '${node.label} column, sorted ${sortSpec.direction == SortDirection.ascending ? 'ascending' : 'descending'}',
        child: InkWell(
          onTap: () => controller.toggleSort(col!.key),
          child: content,
        ),
      );
    }

    return Container(
      alignment: resolved.alignment,
      decoration: BoxDecoration(
        color: resolved.background,
        border: resolved.border?.toBorder(),
      ),
      child: Stack(
        children: [
          Align(alignment: AlignmentDirectional.centerStart, child: content),
          if (col?.resizable == true)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: ResizableHandle(
                onResizeEnd: (totalDx) =>
                    controller.resizeColumn(col!.key, controller.widthOf(col.key) + totalDx),
              ),
            ),
        ],
      ),
    );
  }
}

SortSpec? _findSort(List<SortSpec> sorts, String columnKey) {
  for (final s in sorts) {
    if (s.columnKey == columnKey) return s;
  }
  return null;
}

/// Long-press-drag wrapper for one top-level header cell. Long-press (not
/// plain drag) is used deliberately so it doesn't fight with the header
/// cell's own tap-to-sort gesture.
class _ReorderableHeaderCell extends StatelessWidget {
  final int rootIndex;
  final AdvancedTableController controller;
  final Widget child;

  const _ReorderableHeaderCell({
    required this.rootIndex,
    required this.controller,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<int>(
      onWillAccept: (data) => data != null && data != rootIndex,
      onAccept: (data) => controller.reorderRootColumn(data, rootIndex),
      builder: (context, candidateData, rejectedData) {
        final isDropTarget = candidateData.isNotEmpty;
        return LongPressDraggable<int>(
          data: rootIndex,
          feedback: Material(
            elevation: 4,
            child: Opacity(
              opacity: 0.85,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 220), child: child),
            ),
          ),
          childWhenDragging: Opacity(opacity: 0.3, child: child),
          child: isDropTarget
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                  ),
                  child: child,
                )
              : child,
        );
      },
    );
  }
}
