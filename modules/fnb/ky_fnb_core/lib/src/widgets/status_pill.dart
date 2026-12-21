import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// @deprecated Use [AHStatusPill] directly.
@Deprecated('Use AHStatusPill directly.')
class FnbStatusPill extends StatelessWidget {
  const FnbStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    this.maxWidth = 180,
    this.backgroundAlpha = .1,
    this.borderAlpha = .2,
  }) : assert(maxWidth > 0, 'maxWidth must be greater than zero.');

  final String label;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final double backgroundAlpha;
  final double borderAlpha;

  @override
  Widget build(BuildContext context) => AHStatusPill(
    label: label,
    color: color,
    padding: padding,
    maxWidth: maxWidth,
    backgroundOpacity: backgroundAlpha,
    borderOpacity: borderAlpha,
  );
}
