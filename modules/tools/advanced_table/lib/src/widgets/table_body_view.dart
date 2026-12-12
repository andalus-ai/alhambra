import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/advanced_table_controller.dart';
import '../models/table_cell_data.dart';
import '../models/table_column.dart';
import '../models/table_row_data.dart';
import '../models/table_style.dart';
import 'context_menu_region.dart';
import 'spanned_grid.dart';

/// Called when an inline cell editor commits a new value. The table never
/// mutates `TableRowData` itself — the app owns the data source, so it's
/// responsible for persisting the change (and typically calling
/// `controller.reload()` afterwards to reflect it).
typedef CellEditCallback = void Function(
  TableRowData row,
  TableColumnConfig column,
  dynamic newValue,
);

/// A contiguous run of [FlatRow]s that must be rendered together because a
/// cell in one of them has a rowSpan reaching into the next. The vast
/// majority of blocks are length 1 (a single row), which is what keeps
/// [ListView.builder] virtualization effective for large, mostly
/// non-merged datasets — spans only cost you granularity where they're
/// actually used.
class _RowBlock {
  final List<FlatRow> rows;
  const _RowBlock(this.rows);
  double height(AdvancedTableStyle style) =>
      rows.fold(0.0, (sum, r) => sum + (r.source.rowHeight ?? style.defaultRowHeight));
}

List<_RowBlock> _buildBlocks(List<FlatRow> flatRows) {
  final blocks = <_RowBlock>[];
  var i = 0;
  while (i < flatRows.length) {
    var windowEnd = i + 1;
    var j = i;
    while (j < windowEnd) {
      final cells = flatRows[j].source.cells.values;
      for (final cell in cells) {
        final need = i + (j - i) + cell.span.rowSpan;
        if (need > windowEnd) windowEnd = need.clamp(0, flatRows.length);
      }
      j++;
    }
    blocks.add(_RowBlock(flatRows.sublist(i, windowEnd)));
    i = windowEnd;
  }
  return blocks;
}

class TableBodyView extends StatelessWidget {
  final AdvancedTableController controller;
  final AdvancedTableStyle style;
  final ContextMenuBuilder? contextMenuBuilder;
  final String? treeColumnKey;
  final void Function(TableRowData row)? onRowTap;
  final CellEditCallback? onCellEdit;

  /// The table-wide keyboard focus node, requested whenever a cell is
  /// tapped so arrow-key navigation immediately works afterwards. Owned
  /// by `AdvancedTableView`; left null disables click-to-focus wiring
  /// (the widget still renders fine, just without keyboard nav).
  final FocusNode? tableFocusNode;

  /// Column subset to render — defaults to all visible columns. Pinned
  /// regions pass e.g. `controller.leftPinnedColumns` here so the same
  /// widget renders each frozen slice independently.
  final List<TableColumnConfig>? columnsOverride;

  /// Lets a parent (the pinned-column layout) drive several body regions
  /// off one shared vertical scroll position. Left as null for the
  /// simple, unpinned case where the body owns its own scrolling.
  final ScrollController? verticalController;

  /// Renders a per-row checkbox gutter aligned to this region's rows.
  /// Only the leftmost rendered region should set this true (mirrors
  /// [TableHeaderView.showSelectionColumn]).
  final bool showSelectionColumn;
  final double selectionColumnWidth;

  const TableBodyView({
    super.key,
    required this.controller,
    required this.style,
    this.contextMenuBuilder,
    this.treeColumnKey,
    this.onRowTap,
    this.onCellEdit,
    this.tableFocusNode,
    this.columnsOverride,
    this.verticalController,
    this.showSelectionColumn = false,
    this.selectionColumnWidth = 44,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.isLoading && controller.rows.isEmpty) {
          final cols = columnsOverride ?? controller.columns;
          return _SkeletonRows(
            columnWidths: cols.map((c) => controller.widthOf(c.key)).toList(growable: false),
            rowHeight: style.defaultRowHeight,
          );
        }
        if (controller.error != null) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Failed to load rows: ${controller.error}'),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: controller.reload,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        final flatRows = controller.buildVisibleFlatRows();
        if (flatRows.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No data')),
          );
        }
        final cols = columnsOverride ?? controller.columns;
        final treeKey = treeColumnKey ?? (controller.columns.isNotEmpty ? controller.columns.first.key : null);
        // Block boundaries are derived purely from row data (which cells
        // declare a rowSpan), never from `cols` — this guarantees the
        // left/scrollable/right regions land on identical row heights.
        final blocks = _buildBlocks(flatRows);
        final columnWidths = cols.map((c) => controller.widthOf(c.key)).toList(growable: false);

        const footerHeight = 56.0;
        final showFooter = controller.infiniteScrollEnabled && controller.isLoadingMore;
        final itemCount = blocks.length + (showFooter ? 1 : 0);

        final listView = ListView.builder(
          controller: verticalController,
          itemCount: itemCount,
          itemExtentBuilder: (index, dimensions) =>
              index < blocks.length ? blocks[index].height(style) : footerHeight,
          itemBuilder: (context, index) {
            if (index >= blocks.length) {
              return const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
              );
            }
            final block = blocks[index];
            return _BlockView(
              block: block,
              controller: controller,
              style: style,
              columns: cols,
              columnWidths: columnWidths,
              contextMenuBuilder: contextMenuBuilder,
              treeColumnKey: treeKey,
              onRowTap: onRowTap,
              onCellEdit: onCellEdit,
              tableFocusNode: tableFocusNode,
              showSelectionColumn: showSelectionColumn,
              selectionColumnWidth: selectionColumnWidth,
            );
          },
        );

        if (!controller.infiniteScrollEnabled) return listView;

        // Trigger the next page a little before the user hits bottom.
        // All pinned regions share the same underlying flatRows/blocks,
        // so it's safe for more than one region's listener to fire —
        // `loadMore()` on the controller is itself re-entrancy guarded.
        const prefetchThreshold = 300.0;
        return NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            final metrics = notification.metrics;
            if (metrics.axis == Axis.vertical &&
                metrics.pixels >= metrics.maxScrollExtent - prefetchThreshold) {
              controller.loadMore();
            }
            return false;
          },
          child: listView,
        );
      },
    );
  }
}

class _BlockView extends StatefulWidget {
  final _RowBlock block;
  final AdvancedTableController controller;
  final AdvancedTableStyle style;
  final List<TableColumnConfig> columns;
  final List<double> columnWidths;
  final ContextMenuBuilder? contextMenuBuilder;
  final String? treeColumnKey;
  final void Function(TableRowData row)? onRowTap;
  final CellEditCallback? onCellEdit;
  final FocusNode? tableFocusNode;
  final bool showSelectionColumn;
  final double selectionColumnWidth;

  const _BlockView({
    required this.block,
    required this.controller,
    required this.style,
    required this.columns,
    required this.columnWidths,
    required this.contextMenuBuilder,
    required this.treeColumnKey,
    required this.onRowTap,
    required this.onCellEdit,
    required this.tableFocusNode,
    required this.showSelectionColumn,
    required this.selectionColumnWidth,
  });

  @override
  State<_BlockView> createState() => _BlockViewState();
}

class _BlockViewState extends State<_BlockView> {
  int? _hoveredRelativeRow;

  @override
  Widget build(BuildContext context) {
    final rowHeights = widget.block.rows
        .map((r) => r.source.rowHeight ?? widget.style.defaultRowHeight)
        .toList(growable: false);

    final cells = <GridCellSpec>[];
    for (var r = 0; r < widget.block.rows.length; r++) {
      final flat = widget.block.rows[r];
      for (var c = 0; c < widget.columns.length; c++) {
        final col = widget.columns[c];
        final cellData = flat.source.cells[col.key];
        if (cellData == null) continue; // covered by a preceding rowspan
        cells.add(GridCellSpec(
          col: c,
          row: r,
          span: cellData.span,
          child: MouseRegion(
            onEnter: (_) => setState(() => _hoveredRelativeRow = r),
            onExit: (_) => setState(() => _hoveredRelativeRow = null),
            child: ContextMenuRegion(
              row: flat.source,
              menuBuilder: widget.contextMenuBuilder,
              child: GestureDetector(
                onTap: () {
                  widget.controller.setFocus(flat.source.id, col.key);
                  widget.tableFocusNode?.requestFocus();
                  widget.onRowTap?.call(flat.source);
                },
                onDoubleTap: col.editable
                    ? () => widget.controller.startEdit(flat.source.id, col.key)
                    : null,
                child: _BodyCell(
                  controller: widget.controller,
                  style: widget.style,
                  flat: flat,
                  column: col,
                  columnIndex: c,
                  cellData: cellData,
                  isTreeColumn: col.key == widget.treeColumnKey,
                  hovered: _hoveredRelativeRow == r,
                  onCellEdit: widget.onCellEdit,
                ),
              ),
            ),
          ),
        ));
      }
    }

    final grid = SpannedGrid(columnWidths: widget.columnWidths, rowHeights: rowHeights, cells: cells);
    if (!widget.showSelectionColumn) return grid;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            for (var r = 0; r < widget.block.rows.length; r++)
              SizedBox(
                width: widget.selectionColumnWidth,
                height: rowHeights[r],
                child: Center(
                  child: Checkbox(
                    value: widget.controller.isSelected(widget.block.rows[r].source.id),
                    onChanged: (_) => widget.controller.toggleSelection(widget.block.rows[r].source.id),
                  ),
                ),
              ),
          ],
        ),
        Expanded(child: grid),
      ],
    );
  }
}

class _BodyCell extends StatelessWidget {
  final AdvancedTableController controller;
  final AdvancedTableStyle style;
  final FlatRow flat;
  final TableColumnConfig column;
  final int columnIndex;
  final TableCellData cellData;
  final bool isTreeColumn;
  final bool hovered;
  final CellEditCallback? onCellEdit;

  const _BodyCell({
    required this.controller,
    required this.style,
    required this.flat,
    required this.column,
    required this.columnIndex,
    required this.cellData,
    required this.isTreeColumn,
    required this.hovered,
    required this.onCellEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isOdd = flat.indexInDataset.isOdd;
    final resolved = CellStyle.resolve([
      style.bodyCellStyle,
      isOdd ? style.zebraCellStyle : null,
      column.bodyStyle,
      flat.source.rowStyle,
      cellData.style,
    ]);

    Color? background = resolved.background;
    if (controller.isSelected(flat.source.id)) background = style.selectedColor;
    if (hovered) background = style.hoverColor ?? background;

    final editing = column.editable && controller.isEditing(flat.source.id, column.key);

    void commit(dynamic newValue) {
      onCellEdit?.call(flat.source, column, newValue);
      controller.stopEdit();
    }

    Widget content;
    if (editing) {
      content = column.editorBuilder != null
          ? column.editorBuilder!(context, flat.source, cellData.value, commit)
          : _DefaultCellEditor(
              initialValue: cellData.value,
              validator: column.validator,
              onSubmit: commit,
              onCancel: controller.stopEdit,
            );
    } else {
      content = column.cellBuilder != null
          ? column.cellBuilder!(context, flat.source)
          : Text(
              column.formatter?.call(cellData.value) ?? cellData.value?.toString() ?? '',
              style: resolved.textStyle,
              overflow: TextOverflow.ellipsis,
            );
    }

    if (isTreeColumn && !editing) {
      content = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: flat.depth * style.indentPerTreeLevel),
          if (flat.hasChildren)
            InkWell(
              onTap: () => controller.toggleExpand(flat.source.id),
              child: style.expandIconBuilder?.call(context, flat.isExpanded) ??
                  AnimatedRotation(
                    turns: flat.isExpanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 150),
                    curve: Curves.easeOut,
                    child: const Icon(Icons.chevron_right, size: 18),
                  ),
            )
          else
            const SizedBox(width: 18),
          const SizedBox(width: 4),
          Flexible(child: content),
        ],
      );
    }

    final isFocusedCell = controller.isFocused(flat.source.id, column.key);
    final border = isFocusedCell
        ? Border.all(color: style.focusBorderColor ?? Theme.of(context).colorScheme.primary, width: 2)
        : resolved.border?.toBorder();

    return Semantics(
      label: '${column.label}: ${column.formatter?.call(cellData.value) ?? cellData.value?.toString() ?? ''}',
      child: Container(
        alignment: resolved.alignment,
        padding: resolved.padding,
        decoration: BoxDecoration(color: background, border: border),
        child: content,
      ),
    );
  }
}

/// Default inline editor used when a column is `editable` but doesn't
/// supply a custom `editorBuilder`. A plain text field that commits on
/// Enter/field-submit and cancels on Escape or losing focus without a
/// change.
class _DefaultCellEditor extends StatefulWidget {
  final dynamic initialValue;
  final ValueChanged<dynamic> onSubmit;
  final VoidCallback onCancel;
  final String? Function(dynamic value)? validator;

  const _DefaultCellEditor({
    required this.initialValue,
    required this.onSubmit,
    required this.onCancel,
    this.validator,
  });

  @override
  State<_DefaultCellEditor> createState() => _DefaultCellEditorState();
}

class _DefaultCellEditorState extends State<_DefaultCellEditor> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue?.toString() ?? '');
  late final FocusNode _focusNode = FocusNode();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Runs the validator (if any) and either commits or shows the error
  /// inline, keeping the editor open so the user can fix it — invalid
  /// input never silently reaches `onCellEdit`.
  void _trySubmit(String text) {
    final error = widget.validator?.call(text);
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    widget.onSubmit(text);
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.escape) {
          widget.onCancel();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        autofocus: true,
        decoration: InputDecoration(
          isDense: true,
          border: const OutlineInputBorder(),
          errorText: _errorText,
          errorMaxLines: 2,
        ),
        onChanged: _errorText == null ? null : (_) => setState(() => _errorText = null),
        onSubmitted: _trySubmit,
        onTapOutside: (_) => _trySubmit(_controller.text),
      ),
    );
  }
}

/// Pulsing placeholder rows shown during the *initial* load (no rows to
/// show yet), instead of a plain centered spinner — the modern-feeling
/// "skeleton" pattern most data-heavy apps use now so the eventual
/// layout doesn't jump once real content arrives. Column widths mirror
/// the real header, so the skeleton previews roughly where things will
/// land.
class _SkeletonRows extends StatefulWidget {
  final List<double> columnWidths;
  final double rowHeight;
  final int rowCount;

  const _SkeletonRows({
    required this.columnWidths,
    required this.rowHeight,
    this.rowCount = 10,
  });

  @override
  State<_SkeletonRows> createState() => _SkeletonRowsState();
}

class _SkeletonRowsState extends State<_SkeletonRows> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);
  late final Animation<double> _pulse =
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = Theme.of(context).colorScheme.onSurface;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        // Opacity pulses between ~4% and ~11% of onSurface — subtle, and
        // adapts automatically to light/dark themes since it's derived
        // from onSurface rather than a fixed gray.
        final opacity = 0.04 + _pulse.value * 0.07;
        return ListView.builder(
          itemExtent: widget.rowHeight,
          itemCount: widget.rowCount,
          itemBuilder: (context, index) {
            return Row(
              children: [
                for (final width in widget.columnWidths)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    child: Container(
                      width: (width - 12).clamp(8.0, width),
                      height: (widget.rowHeight - 12).clamp(4.0, widget.rowHeight),
                      decoration: BoxDecoration(
                        color: baseColor.withOpacity(opacity),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
