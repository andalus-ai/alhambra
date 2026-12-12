import 'package:flutter/material.dart';
import '../models/cell_span.dart';

/// One cell to be placed on a [SpannedGrid]: its grid coordinates, span,
/// and the widget content.
class GridCellSpec {
  final int col;
  final int row;
  final CellSpan span;
  final Widget child;
  const GridCellSpec({
    required this.col,
    required this.row,
    required this.span,
    required this.child,
  });
}

/// Renders an arbitrary set of [GridCellSpec]s (each possibly spanning
/// multiple columns/rows) into exact pixel rectangles derived from
/// per-column widths and per-row heights.
///
/// This single widget is reused for both the header (grouped headers)
/// and the body (merged cells), so colspan/rowspan semantics are
/// identical everywhere in the table — one engine, two call sites.
class SpannedGrid extends StatelessWidget {
  final List<double> columnWidths;
  final List<double> rowHeights;
  final List<GridCellSpec> cells;

  const SpannedGrid({
    super.key,
    required this.columnWidths,
    required this.rowHeights,
    required this.cells,
  });

  double get totalWidth => columnWidths.fold(0, (a, b) => a + b);
  double get totalHeight => rowHeights.fold(0, (a, b) => a + b);

  List<double> _prefixSums(List<double> values) {
    final out = List<double>.filled(values.length + 1, 0);
    for (var i = 0; i < values.length; i++) {
      out[i + 1] = out[i] + values[i];
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final colOffsets = _prefixSums(columnWidths);
    final rowOffsets = _prefixSums(rowHeights);

    return SizedBox(
      width: totalWidth,
      height: totalHeight,
      child: Stack(
        children: [
          for (final cell in cells)
            Positioned(
              left: colOffsets[cell.col],
              top: rowOffsets[cell.row],
              width: _spanWidth(colOffsets, cell.col, cell.span.colSpan),
              height: _spanHeight(rowOffsets, cell.row, cell.span.rowSpan),
              child: cell.child,
            ),
        ],
      ),
    );
  }

  double _spanWidth(List<double> colOffsets, int col, int span) {
    final endCol = (col + span).clamp(0, colOffsets.length - 1);
    return colOffsets[endCol] - colOffsets[col];
  }

  double _spanHeight(List<double> rowOffsets, int row, int span) {
    final endRow = (row + span).clamp(0, rowOffsets.length - 1);
    return rowOffsets[endRow] - rowOffsets[row];
  }
}
