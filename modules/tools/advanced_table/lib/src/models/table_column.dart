import 'package:flutter/material.dart';
import 'table_style.dart';
import 'sort_filter.dart';
import 'table_row_data.dart';

/// Which frozen region a column belongs to. Pinned columns stay fixed
/// while the middle region scrolls horizontally — same convention as
/// spreadsheet "freeze panes".
enum ColumnPin { none, left, right }

/// Configuration for one leaf (data-bearing) column.
///
/// Everything is a plain, immutable value object — the widget layer never
/// mutates this; runtime state (current width, sort dir, filter value)
/// lives in the controller so the config stays declarative & reusable.
class TableColumnConfig {
  final String key;
  final String label;
  final double initialWidth;
  final double minWidth;
  final double? maxWidth;
  final bool resizable;
  final bool sortable;
  final bool filterable;
  final FilterType filterType;
  final List<String>? filterOptions; // for FilterType.dropdown
  final RowComparator? comparator; // custom sort override
  final RowFilterPredicate? filterPredicate; // custom filter override
  final CellStyle? headerStyle;
  final CellStyle? bodyStyle;
  final Widget Function(BuildContext context, TableRowData row)? cellBuilder;
  final dynamic Function(TableRowData row)? valueGetter;
  final ColumnPin pin;

  /// Enables inline editing (double-tap a cell, or press Enter while it's
  /// keyboard-focused). The default editor is a plain text field; supply
  /// [editorBuilder] for a custom widget (dropdown, date picker, etc).
  final bool editable;

  /// `onSubmit(newValue)` must be called by the editor when the user
  /// commits a value; the table then invokes `AdvancedTableView.onCellEdit`
  /// and closes the editor. Table state doesn't own row data, so nothing
  /// here mutates `TableRowData` directly — that's the app's job via
  /// `onCellEdit`, keeping the data source as the single source of truth.
  final Widget Function(
    BuildContext context,
    TableRowData row,
    dynamic currentValue,
    ValueChanged<dynamic> onSubmit,
  )? editorBuilder;

  /// Formats [valueOf]'s raw result for display in the default
  /// (non-`cellBuilder`) text rendering — see `TableFormatters` for
  /// ready-made currency/number/percent/date formatters. Ignored when
  /// [cellBuilder] is set, since that already fully controls rendering.
  final String Function(dynamic value)? formatter;

  /// Validates a candidate value from the default cell editor before it's
  /// allowed to commit — return an error message to block the commit (the
  /// editor shows it and keeps editing), or `null` if the value is valid.
  /// Only applies to the built-in default editor; a custom [editorBuilder]
  /// is responsible for its own validation.
  final String? Function(dynamic value)? validator;

  const TableColumnConfig({
    required this.key,
    required this.label,
    this.initialWidth = 150,
    this.minWidth = 60,
    this.maxWidth,
    this.resizable = true,
    this.sortable = true,
    this.filterable = false,
    this.filterType = FilterType.text,
    this.filterOptions,
    this.comparator,
    this.filterPredicate,
    this.headerStyle,
    this.bodyStyle,
    this.cellBuilder,
    this.valueGetter,
    this.pin = ColumnPin.none,
    this.editable = false,
    this.editorBuilder,
    this.formatter,
    this.validator,
  });

  /// Resolves a cell's raw value, preferring an explicit [valueGetter],
  /// then falling back to the row's cell map.
  dynamic valueOf(TableRowData row) {
    if (valueGetter != null) return valueGetter!(row);
    return row.cells[key]?.value;
  }

  TableColumnConfig copyWith({double? initialWidth, ColumnPin? pin, bool? editable}) =>
      TableColumnConfig(
        key: key,
        label: label,
        initialWidth: initialWidth ?? this.initialWidth,
        minWidth: minWidth,
        maxWidth: maxWidth,
        resizable: resizable,
        sortable: sortable,
        filterable: filterable,
        filterType: filterType,
        filterOptions: filterOptions,
        comparator: comparator,
        filterPredicate: filterPredicate,
        headerStyle: headerStyle,
        bodyStyle: bodyStyle,
        cellBuilder: cellBuilder,
        valueGetter: valueGetter,
        pin: pin ?? this.pin,
        editable: editable ?? this.editable,
        editorBuilder: editorBuilder,
        formatter: formatter,
        validator: validator,
      );
}
