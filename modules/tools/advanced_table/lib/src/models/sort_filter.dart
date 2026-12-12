import 'table_row_data.dart';

enum SortDirection { ascending, descending }

class SortSpec {
  final String columnKey;
  final SortDirection direction;
  const SortSpec(this.columnKey, this.direction);
}

/// Pluggable comparator; defaults to comparing `row.valueOf(columnKey)`
/// if the column doesn't provide a custom one.
typedef RowComparator = int Function(TableRowData a, TableRowData b);

/// Pluggable predicate for a column's active filter value.
typedef RowFilterPredicate = bool Function(TableRowData row, dynamic filterValue);

enum FilterType { text, number, dropdown, dateRange, custom }

class FilterSpec {
  final String columnKey;
  final dynamic value;
  const FilterSpec(this.columnKey, this.value);
}
