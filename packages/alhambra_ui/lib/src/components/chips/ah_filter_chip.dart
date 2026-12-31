import 'package:flutter/material.dart';

/// Domain-neutral selectable filter chip with optional result count.
///
/// The caller owns the filter value, label localization, count calculation and
/// state. This component standardizes only the visual and interaction pattern.
class AHFilterChip extends StatelessWidget {
  const AHFilterChip({
    super.key,
    required this.label,
    required this.selected,
    this.count,
    this.onSelected,
    this.selectedColor,
    this.backgroundColor,
    this.labelStyle,
    this.shape = const StadiumBorder(),
    this.showCheckmark = false,
    this.materialTapTargetSize = MaterialTapTargetSize.shrinkWrap,
  }) : assert(count == null || count >= 0);

  final String label;
  final int? count;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final Color? selectedColor;
  final Color? backgroundColor;
  final TextStyle? labelStyle;
  final OutlinedBorder shape;
  final bool showCheckmark;
  final MaterialTapTargetSize materialTapTargetSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final effectiveLabelStyle = labelStyle ??
        theme.textTheme.labelSmall?.copyWith(
          color: selected ? colors.onPrimaryContainer : colors.onSurfaceVariant,
          fontWeight: FontWeight.w800,
        );

    return ChoiceChip(
      selected: selected,
      onSelected: onSelected,
      label: Text(count == null ? label : '$label $count'),
      labelStyle: effectiveLabelStyle,
      selectedColor:
          selectedColor ?? colors.primaryContainer.withValues(alpha: .72),
      backgroundColor: backgroundColor ??
          colors.surfaceContainerHighest.withValues(alpha: .42),
      shape: shape,
      showCheckmark: showCheckmark,
      materialTapTargetSize: materialTapTargetSize,
    );
  }
}
