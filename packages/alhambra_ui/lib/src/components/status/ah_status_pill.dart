import 'package:flutter/material.dart';

/// Domain-neutral compact status label.
///
/// The caller owns the meaning and semantic color of [color]; this component
/// only renders that presentation intent using the active theme typography.
class AHStatusPill extends StatelessWidget {
  const AHStatusPill({
    super.key,
    required this.label,
    required this.color,
    this.icon,
    this.padding = const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    this.maxWidth = 180,
    this.backgroundOpacity = .1,
    this.borderOpacity = .2,
    this.borderRadius = 999,
    this.backgroundColor,
    this.borderColor,
    this.showBorder = true,
    this.textStyle,
    this.iconSize = 13,
    this.iconGap = 4,
  }) : assert(maxWidth > 0, 'maxWidth must be greater than zero.'),
       assert(backgroundOpacity >= 0 && backgroundOpacity <= 1),
       assert(borderOpacity >= 0 && borderOpacity <= 1),
       assert(iconSize > 0),
       assert(iconGap >= 0);

  final String label;
  final Color color;
  final IconData? icon;
  final EdgeInsetsGeometry padding;
  final double maxWidth;
  final double backgroundOpacity;
  final double borderOpacity;
  final double borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;

  /// Whether to draw the default or caller-supplied outline.
  ///
  /// Defaults to true to preserve the original component appearance.
  final bool showBorder;

  /// Optional typography override for contexts with a distinct density scale.
  final TextStyle? textStyle;

  final double iconSize;
  final double iconGap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor ?? color.withValues(alpha: backgroundOpacity),
          borderRadius: BorderRadius.circular(borderRadius),
          border: showBorder
              ? Border.all(
                  color: borderColor ?? color.withValues(alpha: borderOpacity),
                )
              : null,
        ),
        child: Padding(
          padding: padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: iconSize, color: color),
                SizedBox(width: iconGap),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      textStyle ??
                      theme.textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
