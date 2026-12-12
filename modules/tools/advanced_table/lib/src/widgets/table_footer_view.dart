import 'package:flutter/material.dart';
import '../controllers/advanced_table_controller.dart';
import '../models/cell_span.dart';
import '../models/table_column.dart';
import '../models/table_style.dart';
import '../utils/table_grouping.dart';
import 'spanned_grid.dart';

/// A fixed (non-scrolling-vertically) totals/summary row pinned under the
/// body — the "grand total" line most serious data grids have. Reuses
/// [GroupAggregate]/[Aggregators] from the row-grouping utility, so the
/// same aggregate you'd use for a group subtotal works here for a
/// table-wide total.
///
/// Aggregates over whatever's currently *loaded and visible*
/// (`controller.buildVisibleFlatRows()`, tree children included) — for
/// classic pagination that's just the current page, not a true
/// cross-page grand total. If you need an exact grand total over a
/// server-paginated dataset, compute it server-side and pass a
/// pre-computed [GroupAggregate] whose `aggregator` ignores its argument
/// and returns that fixed value instead.
class TableFooterView extends StatelessWidget {
  final AdvancedTableController controller;
  final AdvancedTableStyle style;
  final List<GroupAggregate> aggregates;
  final List<TableColumnConfig>? columnsOverride;

  /// Label shown in the first column when it has no aggregate of its own
  /// (e.g. "Total").
  final String label;

  /// Whether this region is the one that should show [label] at all —
  /// when a table is split into pinned regions, each region's "column 0"
  /// would otherwise independently show the label, so `AdvancedTableView`
  /// sets this false on every region except the actually-leftmost one.
  final bool showLabel;

  const TableFooterView({
    super.key,
    required this.controller,
    required this.style,
    required this.aggregates,
    this.columnsOverride,
    this.label = 'Total',
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final cols = columnsOverride ?? controller.columns;
        final columnWidths = cols.map((c) => controller.widthOf(c.key)).toList(growable: false);
        final visibleRows = controller.buildVisibleFlatRows().map((f) => f.source).toList();

        final cells = <GridCellSpec>[];
        for (var c = 0; c < cols.length; c++) {
          final col = cols[c];
          final matching = aggregates.where((a) => a.columnKey == col.key);
          Widget content;
          if (matching.isNotEmpty) {
            final value = matching.first.aggregator(visibleRows);
            content = Text(
              value?.toString() ?? '',
              style: style.headerCellStyle.textStyle,
              overflow: TextOverflow.ellipsis,
            );
          } else if (c == 0 && showLabel) {
            content = Text(label, style: style.headerCellStyle.textStyle);
          } else {
            content = const SizedBox.shrink();
          }

          cells.add(GridCellSpec(
            col: c,
            row: 0,
            span: CellSpan.single,
            child: Container(
              alignment: style.headerCellStyle.alignment,
              padding: style.headerCellStyle.padding,
              decoration: BoxDecoration(
                color: style.headerCellStyle.background,
                border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outline, width: 1.5)),
              ),
              child: content,
            ),
          ));
        }

        return SpannedGrid(
          columnWidths: columnWidths,
          rowHeights: [style.headerRowHeight],
          cells: cells,
        );
      },
    );
  }
}
