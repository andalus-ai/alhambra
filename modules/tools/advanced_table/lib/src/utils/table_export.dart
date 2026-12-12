import '../models/table_column.dart';
import '../models/table_row_data.dart';

/// Pure, widget-free CSV serialization for table data. Kept separate from
/// the rendering layer so it can be unit tested and reused (e.g. in a
/// background isolate, or a CLI tool) without pulling in Flutter.
class TableCsvExporter {
  /// Flattens (tree-aware, depth-first) and serializes [rows] using
  /// [columns] for column order/labels. Values go through
  /// `column.valueOf(row)` so computed/derived values export correctly,
  /// not just raw cell data.
  ///
  /// [useFormatters] applies each column's `formatter` (if set) before
  /// writing the value — off by default, since a CSV is often meant for
  /// further processing (re-importing, spreadsheet formulas) where a raw
  /// `1234.5` is more useful than a formatted `"$1,234.50"`. Turn it on
  /// if the export is meant to visually match what's on screen instead.
  static String export(
    List<TableRowData> rows,
    List<TableColumnConfig> columns, {
    String fieldSeparator = ',',
    String lineSeparator = '\n',
    bool includeHeader = true,
    bool includeTreeChildren = true,
    bool useFormatters = false,
  }) {
    final buffer = StringBuffer();

    if (includeHeader) {
      buffer.write(columns.map((c) => _escape(c.label, fieldSeparator)).join(fieldSeparator));
      buffer.write(lineSeparator);
    }

    void writeRow(TableRowData row) {
      final fields = columns.map((c) {
        final raw = c.valueOf(row);
        final str = useFormatters && c.formatter != null ? c.formatter!(raw) : _stringify(raw);
        return _escape(str, fieldSeparator);
      });
      buffer.write(fields.join(fieldSeparator));
      buffer.write(lineSeparator);
      if (includeTreeChildren) {
        for (final child in row.children) {
          writeRow(child);
        }
      }
    }

    for (final row in rows) {
      writeRow(row);
    }

    return buffer.toString();
  }

  static String _stringify(dynamic value) => value?.toString() ?? '';

  static String _escape(String value, String fieldSeparator) {
    final needsQuoting =
        value.contains(fieldSeparator) || value.contains('"') || value.contains('\n');
    if (!needsQuoting) return value;
    return '"${value.replaceAll('"', '""')}"';
  }
}
