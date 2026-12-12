import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import '../abstraction/table_data_source.dart';
import '../models/header_node.dart';
import '../models/sort_filter.dart';
import '../models/table_column.dart';
import '../models/table_row_data.dart';

/// Owns *all* mutable table state: sort, filters, pagination, column
/// widths, tree-expansion, selection. Plain [ChangeNotifier] — no
/// build_runner/codegen, and trivially wrappable by Riverpod
/// (`ChangeNotifierProvider`), Provider, Bloc, or plain `AnimatedBuilder`.
///
/// The widget layer is intentionally "dumb": it reads state from here and
/// forwards user gestures back into these methods. This keeps rendering
/// and state fully separated (SoC) and makes the controller reusable
/// outside of Flutter's widget tree (e.g. unit tests).
class AdvancedTableController extends ChangeNotifier {
  AdvancedTableController({
    required this.dataSource,
    required List<HeaderNode> headerRoots,
    int pageSize = 50,
    bool enablePagination = true,
    this.infiniteScrollEnabled = false,
    this.filterDebounce = const Duration(milliseconds: 300),
    this.maxRetries = 0,
    this.retryBackoff = const Duration(milliseconds: 500),
  })  : _headerRoots = List.of(headerRoots), // growable copy, so roots can be reordered
        _pageSize = pageSize,
        _paginationEnabled = enablePagination {
    _columns = headerRoots.expand((h) => h.leafColumns).toList(growable: false);
    for (final c in _columns) {
      _columnWidths[c.key] = c.initialWidth;
    }
    reload();
  }


  final TableDataSource dataSource;

  /// When true, [loadMore] appends subsequent pages onto [rows] instead
  /// of the classic replace-per-page pagination UI. Mutually exclusive
  /// with showing a [PaginationBar] — `AdvancedTableView` hides it
  /// automatically when this is set.
  final bool infiniteScrollEnabled;

  /// How long [setFilter] waits after the last call before actually
  /// triggering a reload — i.e. how long a user can keep typing in a
  /// filter box before it hits the data source. `Duration.zero` disables
  /// debouncing (every keystroke reloads immediately).
  final Duration filterDebounce;
  Timer? _filterDebounceTimer;

  /// Extra attempts after an initial failed [reload]/[loadMore] before
  /// giving up and surfacing the error. `0` (default) disables retrying
  /// — the error surfaces immediately, same as before this existed.
  final int maxRetries;

  /// Base delay before the first retry; doubles each subsequent attempt
  /// (simple exponential backoff) — attempt 1 waits `retryBackoff`,
  /// attempt 2 waits `retryBackoff * 2`, and so on.
  final Duration retryBackoff;

  /// Runs [dataSource.load] with up to [maxRetries] retries on failure,
  /// using exponential backoff between attempts. Shared by [reload] and
  /// [loadMore] so both get the same resilience for free.
  Future<TableDataPage> _loadWithRetry({
    required List<SortSpec> sorts,
    required List<FilterSpec> filters,
    required int page,
    required int pageSize,
    String? globalSearch,
  }) async {
    var attempt = 0;
    while (true) {
      try {
        return await dataSource.load(
          sorts: sorts,
          filters: filters,
          page: page,
          pageSize: pageSize,
          globalSearch: globalSearch,
        );
      } catch (_) {
        attempt++;
        if (attempt > maxRetries) rethrow;
        await Future<void>.delayed(retryBackoff * (1 << (attempt - 1)));
      }
    }
  }

  /// Incremented on every [reload]/[loadMore] call and captured by that
  /// call's closure. If a newer call starts before an older one's async
  /// response arrives, the older response is discarded on arrival — this
  /// is what stops a slow, superseded request (e.g. a request in flight
  /// when the user changes the filter again) from clobbering newer state
  /// with stale rows.
  int _requestGeneration = 0;

  List<HeaderNode> _headerRoots;
  late final List<TableColumnConfig> _columns;

  // --- pagination ---
  int _page = 0;
  int _pageSize;
  bool _paginationEnabled;
  int? _totalCount;

  // --- infinite scroll ---
  bool _hasMore = true;
  bool _loadingMore = false;

  // --- sort / filter ---
  final List<SortSpec> _sorts = [];
  final Map<String, dynamic> _filterValues = {};

  // --- global quick search (OR across all columns; AND'd with the
  // per-column filters above) ---
  String? _globalSearch;

  // --- column widths (resizing) ---
  final Map<String, double> _columnWidths = {};

  // --- tree expansion ---
  final Set<String> _expandedIds = {};

  // --- selection ---
  final Set<String> _selectedIds = {};

  // --- column visibility ---
  final Set<String> _hiddenColumnKeys = {};

  // --- keyboard focus (a single "active cell", by row id + column key so
  // it survives sort/filter/pagination reshuffling indices) ---
  String? _focusedRowId;
  String? _focusedColumnKey;

  // --- inline cell editing ---
  String? _editingRowId;
  String? _editingColumnKey;

  // --- loaded data ---
  List<TableRowData> _rows = [];
  bool _loading = false;
  Object? _error;

  // ---------------- public read accessors ----------------
  List<HeaderNode> get headerRoots => List.unmodifiable(_headerRoots);

  /// All configured columns, including hidden ones — use this to build a
  /// "column chooser" UI. For rendering, use [columns] instead.
  List<TableColumnConfig> get allColumns => _columns;

  /// Header tree with hidden leaves pruned out. Group nodes are kept as
  /// long as at least one child column is still visible.
  List<HeaderNode> get visibleHeaderRoots {
    final visibleKeys =
        _columns.map((c) => c.key).where((k) => !_hiddenColumnKeys.contains(k)).toSet();
    return _headerRoots.map((r) => r.filterLeaves(visibleKeys)).whereType<HeaderNode>().toList();
  }

  /// Depth (number of header rows) of the visible header tree. Pass this
  /// as `forcedDepth` when computing per-pin-region header layouts so the
  /// left/scrollable/right regions stay row-aligned with each other.
  int get headerDepth => computeHeaderLayout(visibleHeaderRoots).depth;

  /// Visible, render-ready columns in header-tree order. This is what all
  /// widgets iterate over; it already excludes hidden columns.
  List<TableColumnConfig> get columns =>
      visibleHeaderRoots.expand((h) => h.leafColumns).toList(growable: false);

  List<TableColumnConfig> get leftPinnedColumns =>
      columns.where((c) => c.pin == ColumnPin.left).toList(growable: false);
  List<TableColumnConfig> get rightPinnedColumns =>
      columns.where((c) => c.pin == ColumnPin.right).toList(growable: false);
  List<TableColumnConfig> get scrollableColumns =>
      columns.where((c) => c.pin == ColumnPin.none).toList(growable: false);

  List<HeaderNode> get leftPinnedHeaderRoots => _headerRootsFor(leftPinnedColumns);
  List<HeaderNode> get rightPinnedHeaderRoots => _headerRootsFor(rightPinnedColumns);
  List<HeaderNode> get scrollableHeaderRoots => _headerRootsFor(scrollableColumns);

  List<HeaderNode> _headerRootsFor(List<TableColumnConfig> cols) {
    final keys = cols.map((c) => c.key).toSet();
    return visibleHeaderRoots.map((r) => r.filterLeaves(keys)).whereType<HeaderNode>().toList();
  }

  bool isColumnHidden(String key) => _hiddenColumnKeys.contains(key);

  String? get focusedRowId => _focusedRowId;
  String? get focusedColumnKey => _focusedColumnKey;
  bool isFocused(String rowId, String columnKey) =>
      _focusedRowId == rowId && _focusedColumnKey == columnKey;

  String? get editingRowId => _editingRowId;
  String? get editingColumnKey => _editingColumnKey;
  bool isEditing(String rowId, String columnKey) =>
      _editingRowId == rowId && _editingColumnKey == columnKey;

  int get page => _page;
  int get pageSize => _pageSize;
  bool get paginationEnabled => _paginationEnabled;
  /// Total rows matching the current filter, or `null` if the data
  /// source reported an unknown total (see [TableDataPage.totalCount]).
  int? get totalCount => _totalCount;

  /// Total page count, or `null` if [totalCount] is unknown — in which
  /// case use [hasNextPage] rather than comparing against [pageCount].
  int? get pageCount {
    if (!_paginationEnabled) return 1;
    final total = _totalCount;
    if (total == null) return null;
    return ((total + _pageSize - 1) ~/ (_pageSize == 0 ? 1 : _pageSize)).clamp(1, 1 << 30);
  }

  /// Whether there's (probably) another page after the current one.
  /// Exact when [totalCount] is known; otherwise falls back to "the
  /// current page came back full, so assume there's more" — the same
  /// heuristic most infinite-scroll APIs use when they don't return an
  /// exact count.
  bool get hasNextPage {
    final total = _totalCount;
    if (total != null) return (_page + 1) * _pageSize < total;
    return _pageSize > 0 && _rows.length >= _pageSize;
  }
  List<SortSpec> get sorts => List.unmodifiable(_sorts);
  Map<String, dynamic> get filterValues => Map.unmodifiable(_filterValues);
  String? get globalSearchQuery => _globalSearch;
  double widthOf(String columnKey) => _columnWidths[columnKey] ?? 150;
  bool isExpanded(String rowId) => _expandedIds.contains(rowId);
  bool isSelected(String rowId) => _selectedIds.contains(rowId);
  List<TableRowData> get rows => _rows;
  bool get isLoading => _loading;
  Object? get error => _error;
  bool get hasMore => _hasMore;
  bool get isLoadingMore => _loadingMore;

  /// Flattens the current page's row tree into render-ready [FlatRow]s,
  /// respecting expand/collapse state. Recomputed on demand (cheap enough
  /// for typical page sizes); for extremely deep trees, memoize per
  /// (rows, expandedIds) if profiling shows a need.
  List<FlatRow> buildVisibleFlatRows() {
    final out = <FlatRow>[];
    var i = 0;
    void visit(TableRowData row, int depth) {
      final expanded = isExpanded(row.id);
      out.add(FlatRow(
        source: row,
        depth: depth,
        isExpanded: expanded,
        hasChildren: row.hasChildren,
        indexInDataset: i++,
      ));
      if (row.hasChildren && expanded) {
        for (final child in row.children) {
          visit(child, depth + 1);
        }
      }
    }

    for (final r in _rows) {
      visit(r, 0);
    }
    return out;
  }

  // ---------------- mutating operations ----------------

  /// Resets to page 0 and (re)loads. Used for the initial load and any
  /// time sort/filter/pageSize changes — always a *replace*, never an
  /// append (that's what [loadMore] is for).
  Future<void> reload() async {
    final myGeneration = ++_requestGeneration;
    _loading = true;
    _error = null;
    _hasMore = true;
    notifyListeners();
    try {
      final result = await _loadWithRetry(
        sorts: _sorts,
        filters: _filterValues.entries
            .map((e) => FilterSpec(e.key, e.value))
            .toList(growable: false),
        page: _paginationEnabled ? _page : 0,
        pageSize: _paginationEnabled ? _pageSize : 0,
        globalSearch: _globalSearch,
      );
      if (myGeneration != _requestGeneration) return; // superseded — discard
      _rows = result.rows;
      _totalCount = result.totalCount;
      if (infiniteScrollEnabled) {
        _hasMore = result.totalCount != null
            ? _rows.length < result.totalCount!
            : _rows.length >= _pageSize && result.rows.isNotEmpty;
      }
    } catch (e) {
      if (myGeneration != _requestGeneration) return;
      _error = e;
    } finally {
      if (myGeneration == _requestGeneration) {
        _loading = false;
        notifyListeners();
      }
    }
  }

  /// Appends the next page onto [rows] instead of replacing them — the
  /// infinite-scroll counterpart to [reload]. No-op if infinite scroll
  /// isn't enabled, a load is already in flight, or there's no more data.
  Future<void> loadMore() async {
    if (!infiniteScrollEnabled || _loadingMore || _loading || !_hasMore) return;
    final myGeneration = ++_requestGeneration;
    _loadingMore = true;
    notifyListeners();
    try {
      final nextPage = _page + 1;
      final result = await _loadWithRetry(
        sorts: _sorts,
        filters: _filterValues.entries
            .map((e) => FilterSpec(e.key, e.value))
            .toList(growable: false),
        page: nextPage,
        pageSize: _pageSize,
        globalSearch: _globalSearch,
      );
      if (myGeneration != _requestGeneration) return; // superseded — discard
      _rows = [..._rows, ...result.rows];
      _totalCount = result.totalCount;
      _page = nextPage;
      _hasMore = result.totalCount != null
          ? _rows.length < result.totalCount! && result.rows.isNotEmpty
          : result.rows.length >= _pageSize && result.rows.isNotEmpty;
    } catch (e) {
      if (myGeneration != _requestGeneration) return;
      _error = e;
    } finally {
      if (myGeneration == _requestGeneration) {
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  /// Warms a cache-wrapped [dataSource] (e.g. [CachingTableDataSource])
  /// with the *next* page in the background, so pressing "next" in
  /// [PaginationBar] feels instant. Harmless but pointless against a
  /// plain, uncached source — it just re-does work `setPage` would do
  /// anyway. Errors are swallowed since this is best-effort.
  Future<void> prefetchNextPage() async {
    if (!_paginationEnabled || !hasNextPage) return;
    try {
      await dataSource.load(
        sorts: _sorts,
        filters:
            _filterValues.entries.map((e) => FilterSpec(e.key, e.value)).toList(growable: false),
        page: _page + 1,
        pageSize: _pageSize,
        globalSearch: _globalSearch,
      );
    } catch (_) {
      // Best-effort prefetch; a real navigation to that page will surface
      // the error normally through reload()'s own error handling.
    }
  }

  /// Moves top-level header node [oldIndex] to [newIndex], reordering
  /// whole columns (or whole grouped-header blocks) at once. Matches the
  /// index convention used by Flutter's `ReorderableListView`.
  ///
  /// Only reorders *top-level* nodes — a grouped header's children always
  /// move together with their group, which keeps colspan/rowspan math
  /// valid without needing to re-balance the tree.
  void reorderRootColumn(int oldIndex, int newIndex) {
    if (oldIndex == newIndex) return;
    if (oldIndex < 0 || oldIndex >= _headerRoots.length) return;
    final item = _headerRoots.removeAt(oldIndex);
    final insertAt = newIndex > oldIndex ? newIndex - 1 : newIndex;
    _headerRoots.insert(insertAt.clamp(0, _headerRoots.length), item);
    notifyListeners();
  }

  /// Cycles a column through: none -> ascending -> descending -> none.
  /// [additive] = true enables multi-column sort (shift-click UX); when
  /// false, sorting one column clears any other active sorts.
  void toggleSort(String columnKey, {bool additive = false}) {
    final idx = _sorts.indexWhere((s) => s.columnKey == columnKey);
    final current = idx == -1 ? null : _sorts[idx];

    if (!additive) _sorts.clear();
    if (idx != -1 && additive) _sorts.removeAt(idx);

    if (current == null) {
      _sorts.add(SortSpec(columnKey, SortDirection.ascending));
    } else if (current.direction == SortDirection.ascending) {
      _sorts.add(SortSpec(columnKey, SortDirection.descending));
    }
    // descending -> omitted entirely, i.e. cycles back to unsorted.

    _page = 0;
    _filterDebounceTimer?.cancel();
    reload();
  }

  /// Updates the filter value for [columnKey] immediately (so
  /// `filterValues` reflects every keystroke right away, keeping a bound
  /// text field feeling responsive), but defers the actual data-source
  /// reload by [filterDebounce] — so typing "alice" doesn't fire five
  /// separate reloads, just one shortly after the last keystroke.
  void setFilter(String columnKey, dynamic value) {
    if (value == null || (value is String && value.isEmpty)) {
      _filterValues.remove(columnKey);
    } else {
      _filterValues[columnKey] = value;
    }
    _page = 0;
    notifyListeners();

    _filterDebounceTimer?.cancel();
    if (filterDebounce == Duration.zero) {
      reload();
    } else {
      _filterDebounceTimer = Timer(filterDebounce, reload);
    }
  }

  void clearFilters() {
    _filterDebounceTimer?.cancel();
    _filterValues.clear();
    _page = 0;
    reload();
  }

  /// Sets (or clears, with `null`/`''`) the free-text global search query
  /// — matches if *any* column contains it, AND'd with any active
  /// per-column filters. Debounced the same way as [setFilter].
  void setGlobalSearch(String? query) {
    _globalSearch = (query == null || query.isEmpty) ? null : query;
    _page = 0;
    notifyListeners();

    _filterDebounceTimer?.cancel();
    if (filterDebounce == Duration.zero) {
      reload();
    } else {
      _filterDebounceTimer = Timer(filterDebounce, reload);
    }
  }

  void clearGlobalSearch() => setGlobalSearch(null);

  /// Jumps to [page]. When [totalCount] is known, clamps to the actual
  /// last page; when unknown, only floors at 0 — trust the caller (e.g. a
  /// "Next" button already gated by [hasNextPage]) not to request a page
  /// past the end, since there's no exact upper bound to clamp against.
  void setPage(int page) {
    _filterDebounceTimer?.cancel();
    final maxPage = pageCount;
    _page = maxPage != null ? page.clamp(0, maxPage - 1) : (page < 0 ? 0 : page);
    reload();
  }

  void setPageSize(int size) {
    _filterDebounceTimer?.cancel();
    _pageSize = size;
    _page = 0;
    reload();
  }

  void resizeColumn(String columnKey, double newWidth) {
    final col = _columns.firstWhere((c) => c.key == columnKey);
    final clamped = newWidth.clamp(col.minWidth, col.maxWidth ?? double.infinity);
    _columnWidths[columnKey] = clamped;
    notifyListeners();
  }

  void toggleExpand(String rowId) {
    if (_expandedIds.contains(rowId)) {
      _expandedIds.remove(rowId);
    } else {
      _expandedIds.add(rowId);
    }
    notifyListeners();
  }

  void expandAll(List<TableRowData> rows) {
    void visit(TableRowData r) {
      if (r.hasChildren) {
        _expandedIds.add(r.id);
        for (final c in r.children) visit(c);
      }
    }
    for (final r in rows) visit(r);
    notifyListeners();
  }

  void collapseAll() {
    _expandedIds.clear();
    notifyListeners();
  }

  void toggleSelection(String rowId, {bool exclusive = false}) {
    if (exclusive) {
      _selectedIds
        ..clear()
        ..add(rowId);
    } else if (_selectedIds.contains(rowId)) {
      _selectedIds.remove(rowId);
    } else {
      _selectedIds.add(rowId);
    }
    notifyListeners();
  }

  Set<String> get selectedIds => Set.unmodifiable(_selectedIds);

  /// True if every currently-visible flat row (current page, expanded
  /// tree nodes included) is selected. Drives a header "select all"
  /// checkbox's tri-state display together with [hasPartialSelection].
  bool get isAllVisibleSelected {
    final visible = buildVisibleFlatRows();
    if (visible.isEmpty) return false;
    return visible.every((r) => _selectedIds.contains(r.source.id));
  }

  bool get hasPartialSelection {
    final visible = buildVisibleFlatRows();
    final selectedCount = visible.where((r) => _selectedIds.contains(r.source.id)).length;
    return selectedCount > 0 && selectedCount < visible.length;
  }

  void selectAllVisible() {
    for (final r in buildVisibleFlatRows()) {
      _selectedIds.add(r.source.id);
    }
    notifyListeners();
  }

  void clearSelection() {
    _selectedIds.clear();
    notifyListeners();
  }

  void toggleSelectAllVisible() {
    if (isAllVisibleSelected) {
      for (final r in buildVisibleFlatRows()) {
        _selectedIds.remove(r.source.id);
      }
    } else {
      selectAllVisible();
    }
    notifyListeners();
  }

  // ---------------- column visibility ----------------

  void hideColumn(String key) {
    _hiddenColumnKeys.add(key);
    notifyListeners();
  }

  void showColumn(String key) {
    _hiddenColumnKeys.remove(key);
    notifyListeners();
  }

  void setColumnVisible(String key, bool visible) =>
      visible ? showColumn(key) : hideColumn(key);

  // ---------------- keyboard focus / navigation ----------------

  void setFocus(String rowId, String columnKey) {
    _focusedRowId = rowId;
    _focusedColumnKey = columnKey;
    notifyListeners();
  }

  void clearFocus() {
    if (_focusedRowId == null && _focusedColumnKey == null) return;
    _focusedRowId = null;
    _focusedColumnKey = null;
    notifyListeners();
  }

  /// Moves the focused cell by [rowDelta] rows / [colDelta] columns among
  /// the currently *visible* flat rows and columns (respecting sort,
  /// filter, pagination and tree-expansion — exactly what's on screen).
  /// If nothing is focused yet, focuses the first row/column instead of
  /// applying the delta, so the first arrow-key press always lands
  /// somewhere sensible.
  void moveFocus(int rowDelta, int colDelta) {
    final flat = buildVisibleFlatRows();
    final cols = columns;
    if (flat.isEmpty || cols.isEmpty) return;

    final hadFocus = _focusedRowId != null && _focusedColumnKey != null;
    var rowIndex = hadFocus ? flat.indexWhere((f) => f.source.id == _focusedRowId) : -1;
    var colIndex = hadFocus ? cols.indexWhere((c) => c.key == _focusedColumnKey) : -1;
    if (rowIndex == -1) rowIndex = 0;
    if (colIndex == -1) colIndex = 0;

    if (hadFocus) {
      rowIndex = (rowIndex + rowDelta).clamp(0, flat.length - 1);
      colIndex = (colIndex + colDelta).clamp(0, cols.length - 1);
    }

    _focusedRowId = flat[rowIndex].source.id;
    _focusedColumnKey = cols[colIndex].key;
    notifyListeners();
  }

  // ---------------- inline cell editing ----------------

  void startEdit(String rowId, String columnKey) {
    _editingRowId = rowId;
    _editingColumnKey = columnKey;
    notifyListeners();
  }

  void stopEdit() {
    if (_editingRowId == null && _editingColumnKey == null) return;
    _editingRowId = null;
    _editingColumnKey = null;
    notifyListeners();
  }

  // ---------------- view-state persistence ----------------

  /// Captures the user's current layout customizations — column widths,
  /// top-level column order, hidden columns, and active sort — as a plain
  /// JSON-safe `Map`. Deliberately excludes things that are compile-time
  /// column *configuration* rather than runtime state a user changed
  /// (pin side, filter/sort/editable capability, cell builders, etc);
  /// those live in your `TableColumnConfig`s and don't need saving.
  ///
  /// Persist this however you like (shared_preferences, a file, a server
  /// call) and pass it back to [restoreViewState] on next launch.
  Map<String, dynamic> exportViewState() {
    return {
      'columnWidths': Map<String, double>.from(_columnWidths),
      'hiddenColumns': _hiddenColumnKeys.toList(),
      'columnOrder': _headerRoots.map((r) => r.id).toList(),
      'sorts': _sorts
          .map((s) => {'key': s.columnKey, 'dir': s.direction.name})
          .toList(),
    };
  }

  /// Restores a state captured by [exportViewState]. Unknown keys (e.g. a
  /// column that no longer exists) are ignored; columns present now but
  /// absent from a saved `columnOrder` are appended at the end — so
  /// adding a new column to your table doesn't break old saved layouts.
  void restoreViewState(Map<String, dynamic> state) {
    final widths = state['columnWidths'];
    if (widths is Map) {
      widths.forEach((key, value) {
        if (value is num && _columnWidths.containsKey(key)) {
          _columnWidths[key as String] = value.toDouble();
        }
      });
    }

    final hidden = state['hiddenColumns'];
    if (hidden is List) {
      _hiddenColumnKeys
        ..clear()
        ..addAll(hidden.cast<String>());
    }

    final order = state['columnOrder'];
    if (order is List) {
      final remaining = {for (final r in _headerRoots) r.id: r};
      final restored = <HeaderNode>[];
      for (final id in order.cast<String>()) {
        final node = remaining.remove(id);
        if (node != null) restored.add(node);
      }
      restored.addAll(remaining.values); // newly-added columns go last
      _headerRoots
        ..clear()
        ..addAll(restored);
    }

    final sorts = state['sorts'];
    if (sorts is List) {
      _sorts.clear();
      for (final entry in sorts) {
        if (entry is! Map) continue;
        final key = entry['key'];
        final dirName = entry['dir'];
        if (key is! String) continue;
        final direction =
            dirName == 'descending' ? SortDirection.descending : SortDirection.ascending;
        _sorts.add(SortSpec(key, direction));
      }
    }

    _page = 0;
    reload();
  }

  /// `exportViewState()` pre-encoded as a JSON string — the common case
  /// for saving to `shared_preferences`, a file, or a server call.
  String exportViewStateJson() => jsonEncode(exportViewState());

  /// Inverse of [exportViewStateJson]. Malformed JSON throws (from
  /// `jsonDecode`); callers persisting untrusted/foreign data should wrap
  /// this in a try/catch and fall back to defaults.
  void restoreViewStateJson(String json) =>
      restoreViewState(jsonDecode(json) as Map<String, dynamic>);

  @override
  void dispose() {
    _filterDebounceTimer?.cancel();
    super.dispose();
  }
}
