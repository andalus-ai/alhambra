import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// @deprecated Use [AHMetricChip] directly.
@Deprecated('Use AHMetricChip directly.')
class FnbMetricChip extends StatelessWidget {
  const FnbMetricChip({
    super.key,
    required this.icon,
    required this.label,
    this.foregroundColor,
    this.backgroundColor,
    this.border,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    this.iconSize = 14,
    this.maxWidth = 220,
    this.outlined = false,
  }) : assert(iconSize > 0, 'iconSize must be greater than zero.'),
       assert(maxWidth > 0, 'maxWidth must be greater than zero.');

  const FnbMetricChip.outlined({
    super.key,
    required this.icon,
    required this.label,
    this.foregroundColor,
    this.maxWidth = 220,
  }) : backgroundColor = null,
       border = null,
       padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
       iconSize = 15,
       outlined = true,
       assert(maxWidth > 0, 'maxWidth must be greater than zero.');

  final IconData icon;
  final String label;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final BoxBorder? border;
  final EdgeInsetsGeometry padding;
  final double iconSize;
  final double maxWidth;
  final bool outlined;

  @override
  Widget build(BuildContext context) => AHMetricChip(
    icon: icon,
    label: label,
    foregroundColor: foregroundColor,
    backgroundColor: backgroundColor,
    border: border,
    padding: padding,
    iconSize: iconSize,
    maxWidth: maxWidth,
    outlined: outlined,
  );
}
