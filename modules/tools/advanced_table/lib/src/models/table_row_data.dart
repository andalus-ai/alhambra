import 'table_cell_data.dart';
import 'table_style.dart';

/// One logical row. Supports an optional [children] list to model a
/// collapsible master/detail or arbitrary-depth tree table; leaf rows
/// simply have an empty children list.
class TableRowData {
  final String id;
  final Map<String, TableCellData> cells;
  final List<TableRowData> children;
  final CellStyle? rowStyle;
  final double? rowHeight; // overrides table default for this row
  final Object? tag; // free-form payload for consumer callbacks

  const TableRowData({
    required this.id,
    required this.cells,
    this.children = const [],
    this.rowStyle,
    this.rowHeight,
    this.tag,
  });

  bool get hasChildren => children.isNotEmpty;

  dynamic valueOf(String columnKey) => cells[columnKey]?.value;
}

/// Internal flattened representation used by the controller/renderer once
/// tree-expansion, sort, filter & pagination have been applied. Not part
/// of the public row model so consumers never construct these directly.
class FlatRow {
  final TableRowData source;
  final int depth;
  final bool isExpanded;
  final bool hasChildren;
  final int indexInDataset; // for zebra striping / selection keys

  const FlatRow({
    required this.source,
    required this.depth,
    required this.isExpanded,
    required this.hasChildren,
    required this.indexInDataset,
  });
}
