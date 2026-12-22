import 'package:flutter/material.dart';

/// Neutral icon-in-a-tonal-container primitive shared across capabilities.
///
/// Supply semantic colors from the consuming capability when the icon carries
/// domain meaning. When omitted, the current theme's secondary container roles
/// are used.
class AHIconBadge extends StatelessWidget {
  const AHIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.size,
    this.iconSize = 18,
    this.padding,
    this.borderRadius = 8,
    this.semanticLabel,
  }) : assert(size == null || size > 0),
       assert(iconSize > 0),
       assert(borderRadius >= 0);

  final IconData icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double? size;
  final double iconSize;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? colors.secondaryContainer,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        icon,
        size: iconSize,
        color: foregroundColor ?? colors.onSecondaryContainer,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
