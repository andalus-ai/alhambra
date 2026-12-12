import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/advanced_table_controller.dart';
import '../models/header_node.dart';
import '../models/table_column.dart';
import '../models/table_row_data.dart';
import '../models/table_style.dart';
import '../utils/table_grouping.dart';
import 'context_menu_region.dart';
import 'filter_row.dart';
import 'pagination_bar.dart';
import 'table_body_view.dart';
import 'table_footer_view.dart';
import 'table_header_view.dart';

/// Public entry-point widget. Everything about its behaviour is driven by
/// the [controller] (state) and [style] (visuals) it's given, so the
/// widget itself stays a thin composition layer — swap either without
/// touching this class, or subclass/wrap it for app-specific presets.
///
/// Automatically switches between two internal layouts:
/// * **Simple** — no pinned columns: header + body scroll horizontally
///   together as one unit (a single shared [SingleChildScrollView]).
/// * **Pinned** — `controller.leftPinnedColumns` / `rightPinnedColumns`
///   non-empty: renders up to three independent regions side by side
///   (frozen-left, scrollable-middle, frozen-right), each with its own
///   header+body pair, kept vertically in sync via linked
///   [ScrollController]s so a single mouse-wheel/drag scrolls all three
///   together.
class AdvancedTableView extends StatefulWidget {
  final AdvancedTableController controller;
  final AdvancedTableStyle style;
  final bool showFilterRow;
  final bool showPagination;
  final bool showSelectionColumn;
  final ContextMenuBuilder? contextMenuBuilder;

  /// Enables long-press drag-and-drop column reordering. Only takes
  /// effect in the unpinned (simple) layout — see
  /// [TableHeaderView.enableColumnReorder] for why pinned regions are
  /// excluded.
  final bool enableColumnReorder;

  /// Column key that renders tree expand/collapse controls. Defaults to
  /// the first visible column when null.
  final String? treeColumnKey;
  final void Function(TableRowData row)? onRowTap;

  /// Called when an inline cell editor commits a value (double-tap a cell,
  /// or press Enter on a keyboard-focused one, when that column is
  /// `editable`). See [CellEditCallback] — the table itself never mutates
  /// row data, so this is required for editing to actually persist
  /// anything.
  final CellEditCallback? onCellEdit;

  /// When non-empty, pins a totals/summary row under the body — see
  /// [TableFooterView] for exactly what it aggregates over and its
  /// pagination caveat.
  final List<GroupAggregate> footerAggregates;
  final String footerLabel;

  const AdvancedTableView({
    super.key,
    required this.controller,
    this.style = const AdvancedTableStyle(),
    this.showFilterRow = false,
    this.showPagination = true,
    this.showSelectionColumn = false,
    this.enableColumnReorder = false,
    this.contextMenuBuilder,
    this.treeColumnKey,
    this.onRowTap,
    this.onCellEdit,
    this.footerAggregates = const [],
    this.footerLabel = 'Total',
  });

  @override
  State<AdvancedTableView> createState() => _AdvancedTableViewState();
}

class _AdvancedTableViewState extends State<AdvancedTableView> {
  final ScrollController _horizontalController = ScrollController();
  final ScrollController _leftVController = ScrollController();
  final ScrollController _midVController = ScrollController();
  final ScrollController _rightVController = ScrollController();
  final FocusNode _tableFocusNode = FocusNode(debugLabel: 'AdvancedTableView');
  bool _syncingV = false;

  static const double _filterRowHeight = 40;
  static const double _paginationBarHeight = 56;

  @override
  void initState() {
    super.initState();
    for (final c in [_leftVController, _midVController, _rightVController]) {
      c.addListener(() => _syncVerticalScroll(c));
    }
  }

  @override
  void dispose() {
    _horizontalController.dispose();
    _leftVController.dispose();
    _midVController.dispose();
    _rightVController.dispose();
    _tableFocusNode.dispose();
    super.dispose();
  }

  /// Mirrors [source]'s offset onto the other two vertical controllers.
  /// Guarded by [_syncingV] so mirroring a change doesn't re-trigger this
  /// listener recursively.
  void _syncVerticalScroll(ScrollController source) {
    if (_syncingV || !source.hasClients) return;
    _syncingV = true;
    for (final c in [_leftVController, _midVController, _rightVController]) {
      if (identical(c, source) || !c.hasClients) continue;
      final target = source.offset.clamp(c.position.minScrollExtent, c.position.maxScrollExtent);
      if (c.offset != target) c.jumpTo(target);
    }
    _syncingV = false;
  }

  /// Arrow keys move the focused cell; Enter opens an editor if the
  /// focused column is editable; Escape cancels an in-progress edit.
  /// Ignored while an editor's own text field has focus, so the editor's
  /// text input isn't hijacked by table-level navigation.
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final controller = widget.controller;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        controller.moveFocus(1, 0);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp:
        controller.moveFocus(-1, 0);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowLeft:
        controller.moveFocus(0, -1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowRight:
        controller.moveFocus(0, 1);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.enter:
      case LogicalKeyboardKey.numpadEnter:
        final rowId = controller.focusedRowId;
        final colKey = controller.focusedColumnKey;
        if (rowId != null && colKey != null) {
          final col = controller.columns.where((c) => c.key == colKey);
          if (col.isNotEmpty && col.first.editable) {
            controller.startEdit(rowId, colKey);
          }
        }
        return KeyEventResult.handled;
      case LogicalKeyboardKey.escape:
        controller.stopEdit();
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final hasPinning = widget.controller.leftPinnedColumns.isNotEmpty ||
            widget.controller.rightPinnedColumns.isNotEmpty;
        // Infinite scroll and page-based pagination are mutually
        // exclusive UX; the controller keeps loading pages internally
        // either way, but the PaginationBar only makes sense for the
        // classic paged mode.
        final showPagination = widget.showPagination && !widget.controller.infiniteScrollEnabled;

        return LayoutBuilder(
          builder: (context, constraints) {
            final bodyHeight = constraints.maxHeight -
                widget.style.headerRowHeight -
                (widget.showFilterRow ? _filterRowHeight : 0) -
                (widget.footerAggregates.isNotEmpty ? widget.style.headerRowHeight : 0) -
                (showPagination ? _paginationBarHeight : 0);

            final tableArea = hasPinning
                ? _buildPinnedLayout(bodyHeight)
                : _buildSimpleLayout(constraints, bodyHeight);

            final focusableTableArea = Focus(
              focusNode: _tableFocusNode,
              onKeyEvent: _handleKey,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => _tableFocusNode.requestFocus(),
                child: tableArea,
              ),
            );

            return Column(
              children: [
                Expanded(child: focusableTableArea),
                if (showPagination) PaginationBar(controller: widget.controller),
              ],
            );
          },
        );
      },
    );
  }

  // ---------------- simple (no pinned columns) layout ----------------

  Widget _buildSimpleLayout(BoxConstraints constraints, double bodyHeight) {
    final contentWidth = _sumWidths(widget.controller.columns);
    return Scrollbar(
      controller: _horizontalController,
      thumbVisibility: true,
      notificationPredicate: (n) => n.depth == 0,
      child: SingleChildScrollView(
        controller: _horizontalController,
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: contentWidth.clamp(constraints.maxWidth, double.infinity),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TableHeaderView(
                controller: widget.controller,
                style: widget.style,
                showSelectionColumn: widget.showSelectionColumn,
                enableColumnReorder: widget.enableColumnReorder,
              ),
              if (widget.showFilterRow)
                _filterRowWithGutter(null, showGutter: widget.showSelectionColumn),
              SizedBox(
                height: bodyHeight,
                child: TableBodyView(
                  controller: widget.controller,
                  style: widget.style,
                  contextMenuBuilder: widget.contextMenuBuilder,
                  treeColumnKey: widget.treeColumnKey,
                  onRowTap: widget.onRowTap,
                  onCellEdit: widget.onCellEdit,
                  tableFocusNode: _tableFocusNode,
                  showSelectionColumn: widget.showSelectionColumn,
                ),
              ),
              if (widget.footerAggregates.isNotEmpty)
                TableFooterView(
                  controller: widget.controller,
                  style: widget.style,
                  aggregates: widget.footerAggregates,
                  label: widget.footerLabel,
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------- pinned (frozen left/right columns) layout --------

  Widget _buildPinnedLayout(double bodyHeight) {
    final left = widget.controller.leftPinnedColumns;
    final right = widget.controller.rightPinnedColumns;
    final mid = widget.controller.scrollableColumns;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (left.isNotEmpty)
          _pinnedRegion(
            columns: left,
            headerRoots: widget.controller.leftPinnedHeaderRoots,
            verticalController: _leftVController,
            bodyHeight: bodyHeight,
            showSelectionColumn: widget.showSelectionColumn,
            showFooterLabel: true,
            width: _sumWidths(left) + (widget.showSelectionColumn ? 44 : 0),
          ),
        if (left.isNotEmpty) const VerticalDivider(width: 1, thickness: 1),
        Expanded(
          child: Scrollbar(
            controller: _horizontalController,
            thumbVisibility: true,
            notificationPredicate: (n) => n.depth == 0,
            child: SingleChildScrollView(
              controller: _horizontalController,
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: _sumWidths(mid),
                child: _pinnedRegionContent(
                  columns: mid,
                  headerRoots: widget.controller.scrollableHeaderRoots,
                  verticalController: _midVController,
                  bodyHeight: bodyHeight,
                  showSelectionColumn: left.isEmpty && widget.showSelectionColumn,
                  showFooterLabel: left.isEmpty,
                ),
              ),
            ),
          ),
        ),
        if (right.isNotEmpty) const VerticalDivider(width: 1, thickness: 1),
        if (right.isNotEmpty)
          _pinnedRegion(
            columns: right,
            headerRoots: widget.controller.rightPinnedHeaderRoots,
            verticalController: _rightVController,
            bodyHeight: bodyHeight,
            showSelectionColumn: false,
            showFooterLabel: false,
            width: _sumWidths(right),
          ),
      ],
    );
  }

  Widget _pinnedRegion({
    required List<TableColumnConfig> columns,
    required List<HeaderNode> headerRoots,
    required ScrollController verticalController,
    required double bodyHeight,
    required bool showSelectionColumn,
    required bool showFooterLabel,
    required double width,
  }) {
    return SizedBox(
      width: width,
      child: _pinnedRegionContent(
        columns: columns,
        headerRoots: headerRoots,
        verticalController: verticalController,
        bodyHeight: bodyHeight,
        showSelectionColumn: showSelectionColumn,
        showFooterLabel: showFooterLabel,
      ),
    );
  }

  Widget _pinnedRegionContent({
    required List<TableColumnConfig> columns,
    required List<HeaderNode> headerRoots,
    required ScrollController verticalController,
    required double bodyHeight,
    required bool showSelectionColumn,
    required bool showFooterLabel,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TableHeaderView(
          controller: widget.controller,
          style: widget.style,
          columnsOverride: columns,
          headerRootsOverride: headerRoots,
          forcedDepth: widget.controller.headerDepth,
          showSelectionColumn: showSelectionColumn,
        ),
        if (widget.showFilterRow) _filterRowWithGutter(columns, showGutter: showSelectionColumn),
        SizedBox(
          height: bodyHeight,
          child: TableBodyView(
            controller: widget.controller,
            style: widget.style,
            columnsOverride: columns,
            verticalController: verticalController,
            contextMenuBuilder: widget.contextMenuBuilder,
            treeColumnKey: widget.treeColumnKey,
            onRowTap: widget.onRowTap,
            onCellEdit: widget.onCellEdit,
            tableFocusNode: _tableFocusNode,
            showSelectionColumn: showSelectionColumn,
          ),
        ),
        if (widget.footerAggregates.isNotEmpty)
          TableFooterView(
            controller: widget.controller,
            style: widget.style,
            aggregates: widget.footerAggregates,
            columnsOverride: columns,
            label: widget.footerLabel,
            showLabel: showFooterLabel,
          ),
      ],
    );
  }

  Widget _filterRowWithGutter(List<TableColumnConfig>? columns, {bool showGutter = false}) {
    final row =
        FilterRowView(controller: widget.controller, style: widget.style, columnsOverride: columns);
    if (!showGutter) return row;
    return Row(children: [const SizedBox(width: 44, height: _filterRowHeight), row]);
  }

  double _sumWidths(List<TableColumnConfig> cols) =>
      cols.fold(0.0, (sum, c) => sum + widget.controller.widthOf(c.key));
}
