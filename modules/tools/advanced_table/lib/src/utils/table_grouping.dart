import '../abstraction/table_data_source.dart';
import '../models/sort_filter.dart';
import '../models/table_cell_data.dart';
import '../models/table_row_data.dart';

/// Computes one aggregate cell value for a group, from the group's member
/// rows. See [Aggregators] for ready-made sum/average/count/min/max.
class GroupAggregate {
  final String columnKey;
  final dynamic Function(List<TableRowData> groupRows) aggregator;
  const GroupAggregate(this.columnKey, this.aggregator);
}

/// Ready-made aggregator functions for [GroupAggregate]. Each returns a
/// `dynamic Function(List<TableRowData>)` suitable for
/// `GroupAggregate(columnKey, Aggregators.sum(sourceColumnKey))`.
class Aggregators {
  static num _numOf(TableRowData row, String columnKey) => (row.valueOf(columnKey) as num?) ?? 0;

  static dynamic Function(List<TableRowData>) sum(String columnKey) =>
      (rows) => rows.fold<num>(0, (s, r) => s + _numOf(r, columnKey));

  static dynamic Function(List<TableRowData>) average(String columnKey) => (rows) =>
      rows.isEmpty ? 0 : rows.fold<num>(0, (s, r) => s + _numOf(r, columnKey)) / rows.length;

  static dynamic Function(List<TableRowData>) count() => (rows) => rows.length;

  static dynamic Function(List<TableRowData>) min(String columnKey) => (rows) => rows.isEmpty
      ? null
      : rows.map((r) => _numOf(r, columnKey)).reduce((a, b) => a < b ? a : b);

  static dynamic Function(List<TableRowData>) max(String columnKey) => (rows) => rows.isEmpty
      ? null
      : rows.map((r) => _numOf(r, columnKey)).reduce((a, b) => a > b ? a : b);
}

/// Groups a flat row list by a column's value into the same tree structure
/// `TableRowData.children` already uses for master-detail rows — so
/// grouping gets collapse/expand, indentation and rendering for free,
/// with no widget-layer changes at all. Each group becomes a synthetic
/// parent row whose `children` are the original member rows.
///
/// Typical usage: wrap your existing rows once, before handing them to
/// `InMemoryTableDataSource` (or use [GroupingTableDataSource] to group
/// dynamically after another source loads).
class RowGrouper {
  /// Groups [rows] by the value of [groupColumnKey] (via `row.valueOf`,
  /// so computed/`valueGetter` columns work too). Group order follows
  /// first-occurrence order in [rows] — pass already-sorted rows if you
  /// want alphabetical/numeric group order.
  ///
  /// [aggregates] populate extra cells on the synthetic group row (e.g. a
  /// sum of a numeric column) so a group looks like a subtotal line.
  /// [groupLabelBuilder] customizes the group row's own label cell;
  /// defaults to `"<value> (<count>)"`.
  static List<TableRowData> groupBy(
    List<TableRowData> rows,
    String groupColumnKey, {
    List<GroupAggregate> aggregates = const [],
    String Function(dynamic groupValue, int memberCount)? groupLabelBuilder,
  }) {
    final membersByValue = <dynamic, List<TableRowData>>{};
    final order = <dynamic>[];
    for (final row in rows) {
      final value = row.valueOf(groupColumnKey);
      if (!membersByValue.containsKey(value)) {
        membersByValue[value] = [];
        order.add(value);
      }
      membersByValue[value]!.add(row);
    }

    return [
      for (final value in order)
        _buildGroupRow(
          value,
          membersByValue[value]!,
          groupColumnKey,
          aggregates,
          groupLabelBuilder,
        ),
    ];
  }

  static TableRowData _buildGroupRow(
    dynamic value,
    List<TableRowData> members,
    String groupColumnKey,
    List<GroupAggregate> aggregates,
    String Function(dynamic, int)? labelBuilder,
  ) {
    final label = labelBuilder != null
        ? labelBuilder(value, members.length)
        : '${value ?? '(none)'} (${members.length})';

    final cells = <String, TableCellData>{
      groupColumnKey: TableCellData(value: label),
    };
    for (final agg in aggregates) {
      cells[agg.columnKey] = TableCellData(value: agg.aggregator(members));
    }

    return TableRowData(
      id: 'group::$groupColumnKey::$value',
      cells: cells,
      children: members,
    );
  }
}

/// Wraps another [TableDataSource] and groups its result by
/// [groupColumnKey] before handing rows to the controller.
///
/// Important: grouping only makes sense over the *entire* filtered/sorted
/// result set (a group can't be split across pages), so this wrapper
/// always fetches the inner source's full result (`page: 0, pageSize: 0`)
/// and returns the grouped rows as a single page. Pair it with
/// `AdvancedTableController(enablePagination: false)` — classic
/// page-based pagination and row grouping don't compose.
class GroupingTableDataSource implements TableDataSource {
  final TableDataSource inner;
  final String groupColumnKey;
  final List<GroupAggregate> aggregates;
  final String Function(dynamic groupValue, int memberCount)? groupLabelBuilder;

  GroupingTableDataSource(
    this.inner, {
    required this.groupColumnKey,
    this.aggregates = const [],
    this.groupLabelBuilder,
  });

  @override
  Future<TableDataPage> load({
    required List<SortSpec> sorts,
    required List<FilterSpec> filters,
    required int page,
    required int pageSize,
    String? globalSearch,
  }) async {
    final result = await inner.load(
      sorts: sorts,
      filters: filters,
      page: 0,
      pageSize: 0,
      globalSearch: globalSearch,
    );
    final grouped = RowGrouper.groupBy(
      result.rows,
      groupColumnKey,
      aggregates: aggregates,
      groupLabelBuilder: groupLabelBuilder,
    );
    return TableDataPage(rows: grouped, totalCount: grouped.length);
  }
}
