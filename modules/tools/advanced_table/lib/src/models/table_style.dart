import 'package:flutter/material.dart';

/// Per-side border definition so every cell can independently configure
/// top/right/bottom/left strokes (thickness + color + style).
class CellBorder {
  final BorderSide top;
  final BorderSide right;
  final BorderSide bottom;
  final BorderSide left;

  const CellBorder({
    this.top = BorderSide.none,
    this.right = BorderSide.none,
    this.bottom = BorderSide.none,
    this.left = BorderSide.none,
  });

  factory CellBorder.all({
    Color color = const Color(0xFFE0E0E0),
    double width = 1,
  }) {
    final side = BorderSide(color: color, width: width);
    return CellBorder(top: side, right: side, bottom: side, left: side);
  }

  factory CellBorder.symmetric({
    BorderSide? horizontal,
    BorderSide? vertical,
  }) =>
      CellBorder(
        top: horizontal ?? BorderSide.none,
        bottom: horizontal ?? BorderSide.none,
        left: vertical ?? BorderSide.none,
        right: vertical ?? BorderSide.none,
      );

  Border toBorder() => Border(top: top, right: right, bottom: bottom, left: left);

  CellBorder merge(CellBorder? other) {
    if (other == null) return this;
    return CellBorder(
      top: other.top != BorderSide.none ? other.top : top,
      right: other.right != BorderSide.none ? other.right : right,
      bottom: other.bottom != BorderSide.none ? other.bottom : bottom,
      left: other.left != BorderSide.none ? other.left : left,
    );
  }
}

/// Visual configuration for a single cell (header or body). Any field left
/// null falls back to the row/column/table-level default, resolved by
/// [CellStyle.resolve].
class CellStyle {
  final Color? background;
  final TextStyle? textStyle;
  final AlignmentGeometry? alignment;
  final EdgeInsetsGeometry? padding;
  final CellBorder? border;

  const CellStyle({
    this.background,
    this.textStyle,
    this.alignment,
    this.padding,
    this.border,
  });

  static CellStyle resolve(List<CellStyle?> layers) {
    Color? background;
    TextStyle? textStyle;
    AlignmentGeometry? alignment;
    EdgeInsetsGeometry? padding;
    CellBorder? border;
    // Later (more specific) layers override earlier (more general) ones.
    for (final layer in layers) {
      if (layer == null) continue;
      background = layer.background ?? background;
      textStyle = layer.textStyle ?? textStyle;
      alignment = layer.alignment ?? alignment;
      padding = layer.padding ?? padding;
      border = layer.border ?? border;
    }
    return CellStyle(
      background: background,
      textStyle: textStyle,
      alignment: alignment,
      padding: padding,
      border: border,
    );
  }
}

/// Row-height presets matching the density options common in modern data
/// tools (Notion, Linear, Airtable-style "compact / comfortable" toggles).
enum TableDensity { compact, standard, comfortable }

/// Table-wide style defaults. Every knob here is optional and overridable
/// per column / per row / per cell for full configurability.
class AdvancedTableStyle {
  final double defaultRowHeight;
  final double headerRowHeight;
  final CellStyle headerCellStyle;
  final CellStyle bodyCellStyle;
  final CellStyle? zebraCellStyle; // applied to odd rows if non-null
  final Color? hoverColor;
  final Color? selectedColor;

  /// Border drawn around the keyboard-focused cell. Null falls back to
  /// the ambient theme's primary color at render time.
  final Color? focusBorderColor;
  final double indentPerTreeLevel;
  final Widget Function(BuildContext context, bool expanded)? expandIconBuilder;

  const AdvancedTableStyle({
    this.defaultRowHeight = 44,
    this.headerRowHeight = 44,
    this.headerCellStyle = const CellStyle(
      background: Color(0xFFF5F5F5),
      textStyle: TextStyle(fontWeight: FontWeight.w600),
      alignment: AlignmentDirectional.centerStart,
      padding: EdgeInsets.symmetric(horizontal: 12),
      border: CellBorder(
        right: BorderSide(color: Color(0xFFE0E0E0)),
        bottom: BorderSide(color: Color(0xFFBDBDBD), width: 1.5),
      ),
    ),
    this.bodyCellStyle = const CellStyle(
      alignment: AlignmentDirectional.centerStart,
      padding: EdgeInsets.symmetric(horizontal: 12),
      border: CellBorder(
        right: BorderSide(color: Color(0xFFF0F0F0)),
        bottom: BorderSide(color: Color(0xFFF0F0F0)),
      ),
    ),
    this.zebraCellStyle = const CellStyle(background: Color(0xFFFAFAFA)),
    this.hoverColor = const Color(0xFFF0F7FF),
    this.selectedColor = const Color(0xFFE3F2FD),
    this.focusBorderColor,
    this.indentPerTreeLevel = 20,
    this.expandIconBuilder,
  });

  /// Derives a style from the ambient `Theme`, so the table automatically
  /// follows the app's Material 3 color scheme (including dark mode)
  /// instead of the fixed light-mode hex colors in the default
  /// constructor. Colors are built by blending `onSurface` into `surface`
  /// at low opacity rather than reaching for newer tonal `ColorScheme`
  /// roles (`surfaceContainerHighest` etc), so this works across a wider
  /// range of Flutter versions.
  factory AdvancedTableStyle.fromTheme(
    BuildContext context, {
    TableDensity density = TableDensity.standard,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final rowHeight = switch (density) {
      TableDensity.compact => 32.0,
      TableDensity.standard => 44.0,
      TableDensity.comfortable => 56.0,
    };
    final horizontalPadding = switch (density) {
      TableDensity.compact => 8.0,
      TableDensity.standard => 12.0,
      TableDensity.comfortable => 16.0,
    };

    final headerBg = Color.alphaBlend(scheme.onSurface.withOpacity(0.045), scheme.surface);
    final zebraBg = Color.alphaBlend(scheme.onSurface.withOpacity(0.02), scheme.surface);
    final borderColor = scheme.outlineVariant.withOpacity(0.6);

    return AdvancedTableStyle(
      defaultRowHeight: rowHeight,
      headerRowHeight: rowHeight,
      headerCellStyle: CellStyle(
        background: headerBg,
        textStyle: TextStyle(fontWeight: FontWeight.w600, color: scheme.onSurface),
        alignment: AlignmentDirectional.centerStart,
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        border: CellBorder(
          right: BorderSide(color: borderColor),
          bottom: BorderSide(color: scheme.outline, width: 1.5),
        ),
      ),
      bodyCellStyle: CellStyle(
        alignment: AlignmentDirectional.centerStart,
        textStyle: TextStyle(color: scheme.onSurface),
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        border: CellBorder(
          right: BorderSide(color: borderColor),
          bottom: BorderSide(color: borderColor),
        ),
      ),
      zebraCellStyle: CellStyle(background: zebraBg),
      hoverColor: scheme.primary.withOpacity(0.06),
      selectedColor: scheme.primary.withOpacity(0.12),
      focusBorderColor: scheme.primary,
      indentPerTreeLevel: density == TableDensity.compact ? 16 : 20,
    );
  }
}
