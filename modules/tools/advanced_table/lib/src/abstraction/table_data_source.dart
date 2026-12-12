import '../models/table_row_data.dart';
import '../models/sort_filter.dart';
import '../models/table_column.dart';

/// Result of a [TableDataSource.load] call.
class TableDataPage {
  final List<TableRowData> rows;

  /// Total rows matching the current filter, across all pages. `null`
  /// means "unknown" — for a backend where `COUNT(*)` over the full
  /// filtered result is expensive or infeasible (common with genuinely
  /// large datasets), report `null` here instead of paying for an exact
  /// count. The controller falls back to a "at least one more page"
  /// heuristic (a full page came back, so assume there's more) instead
  /// of exact page math; see `AdvancedTableController.hasNextPage`.
  final int? totalCount;
  const TableDataPage({required this.rows, required this.totalCount});
}

/// Abstraction boundary between "where rows come from" and "how they're
/// rendered". The widget layer only ever talks to this interface, so
/// swapping an in-memory list for a paged REST/GraphQL/DB-backed source
/// later requires zero changes to controller or widgets — this is the
/// primary lever for supporting arbitrarily large datasets.
abstract class TableDataSource {
  /// Load one page of rows given the current sort/filter/pagination state.
  /// Implementations decide whether this is instant (in-memory) or async
  /// (network/DB) — the controller awaits it either way.
  ///
  /// [globalSearch], when non-null and non-empty, is a single free-text
  /// query that should match if *any* column contains it (OR semantics)
  /// — distinct from [filters], which are per-column and AND'd together.
  /// This is what powers `AdvancedTableController.setGlobalSearch` /
  /// `QuickSearchField`, the "search everything" box modern data tools
  /// tend to have alongside (not instead of) per-column filters.
  Future<TableDataPage> load({
    required List<SortSpec> sorts,
    required List<FilterSpec> filters,
    required int page,
    required int pageSize,
    String? globalSearch,
  });
}

/// Callback-based [TableDataSource] for wiring a real backend (REST,
/// GraphQL, gRPC, local DB…) without writing a boilerplate subclass —
/// just hand it a function matching your API call.
///
/// Example:
/// ```dart
/// final source = CallbackTableDataSource((sorts, filters, page, pageSize, globalSearch) async {
///   final resp = await api.fetchEmployees(
///     sortBy: sorts.isEmpty ? null : sorts.first.columnKey,
///     search: globalSearch,
///     columnFilters: filters,
///     page: page,
///     pageSize: pageSize,
///   );
///   return TableDataPage(rows: resp.rows.map(_toRowData).toList(), totalCount: resp.total);
/// });
/// ```
class CallbackTableDataSource implements TableDataSource {
  final Future<TableDataPage> Function(
    List<SortSpec> sorts,
    List<FilterSpec> filters,
    int page,
    int pageSize,
    String? globalSearch,
  ) onLoad;

  CallbackTableDataSource(this.onLoad);

  @override
  Future<TableDataPage> load({
    required List<SortSpec> sorts,
    required List<FilterSpec> filters,
    required int page,
    required int pageSize,
    String? globalSearch,
  }) =>
      onLoad(sorts, filters, page, pageSize, globalSearch);
}

/// Default synchronous, in-memory implementation. Good for small/medium
/// datasets or as a reference implementation to model async sources on.
class InMemoryTableDataSource implements TableDataSource {
  List<TableRowData> _allRows;
  final List<TableColumnConfig> columns;

  InMemoryTableDataSource(List<TableRowData> rows, {required this.columns}) : _allRows = rows;

  /// Replaces the row identified by [rowId] — searching nested tree
  /// children too — with `transform(oldRow)`. This is the reference
  /// pattern for wiring `AdvancedTableView.onCellEdit` back into an
  /// in-memory source: call this, then `controller.reload()` to refresh
  /// what's on screen. A server-backed [TableDataSource] would instead
  /// send the edit to your API and rely on the next `load()` to reflect it.
  void updateRow(String rowId, TableRowData Function(TableRowData old) transform) {
    List<TableRowData> apply(List<TableRowData> rows) => [
          for (final r in rows)
            if (r.id == rowId)
              transform(r)
            else if (r.hasChildren)
              TableRowData(
                id: r.id,
                cells: r.cells,
                children: apply(r.children),
                rowStyle: r.rowStyle,
                rowHeight: r.rowHeight,
                tag: r.tag,
              )
            else
              r,
        ];
    _allRows = apply(_allRows);
  }

  @override
  Future<TableDataPage> load({
    required List<SortSpec> sorts,
    required List<FilterSpec> filters,
    required int page,
    required int pageSize,
    String? globalSearch,
  }) async {
    var rows = List<TableRowData>.from(_allRows);

    // Filtering (tree-aware: a parent stays if it or any descendant matches).
    if (filters.isNotEmpty) {
      rows = rows.where((r) => _matchesAllFilters(r, filters)).toList();
    }

    // Global search: OR across every column, AND'd with the per-column
    // filters above (a row must pass both to survive).
    if (globalSearch != null && globalSearch.isNotEmpty) {
      rows = rows.where((r) => _matchesGlobalSearch(r, globalSearch)).toList();
    }

    // Sorting (top-level only; children keep source order — override via
    // a custom TableDataSource if you need recursive tree sorting).
    if (sorts.isNotEmpty) {
      rows.sort((a, b) {
        for (final s in sorts) {
          final col = columns.firstWhere((c) => c.key == s.columnKey);
          final cmp = col.comparator != null
              ? col.comparator!(a, b)
              : _defaultCompare(col.valueOf(a), col.valueOf(b));
          if (cmp != 0) return s.direction == SortDirection.ascending ? cmp : -cmp;
        }
        return 0;
      });
    }

    final total = rows.length;
    final start = (page * pageSize).clamp(0, total);
    final end = (start + pageSize).clamp(0, total);
    final pageRows = pageSize <= 0 ? rows : rows.sublist(start, end);

    return TableDataPage(rows: pageRows, totalCount: total);
  }

  bool _matchesGlobalSearch(TableRowData row, String query) {
    final lower = query.toLowerCase();
    final selfMatches = columns.any((c) {
      final value = c.valueOf(row);
      return value != null && value.toString().toLowerCase().contains(lower);
    });
    if (selfMatches) return true;
    return row.children.any((c) => _matchesGlobalSearch(c, query));
  }

  bool _matchesAllFilters(TableRowData row, List<FilterSpec> filters) {
    bool selfMatches = filters.every((f) {
      final col = columns.firstWhere((c) => c.key == f.columnKey);
      if (col.filterPredicate != null) return col.filterPredicate!(row, f.value);
      return _defaultFilter(col.valueOf(row), f.value);
    });
    if (selfMatches) return true;
    return row.children.any((c) => _matchesAllFilters(c, filters));
  }

  bool _defaultFilter(dynamic value, dynamic filterValue) {
    if (filterValue == null || (filterValue is String && filterValue.isEmpty)) {
      return true;
    }
    return value.toString().toLowerCase().contains(filterValue.toString().toLowerCase());
  }

  int _defaultCompare(dynamic a, dynamic b) {
    if (a == null && b == null) return 0;
    if (a == null) return -1;
    if (b == null) return 1;
    if (a is Comparable && b is Comparable) return a.compareTo(b);
    return a.toString().compareTo(b.toString());
  }
}
