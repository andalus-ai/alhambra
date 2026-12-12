import 'cell_span.dart';
import 'table_style.dart';

/// A single body cell's data. `value` is the raw domain value (used by
/// default rendering, sorting & filtering); `style`/`span` let a specific
/// cell (e.g. a merged summary cell) override column-level defaults.
class TableCellData {
  final dynamic value;
  final CellStyle? style;
  final CellSpan span;

  const TableCellData({this.value, this.style, this.span = CellSpan.single});
}
