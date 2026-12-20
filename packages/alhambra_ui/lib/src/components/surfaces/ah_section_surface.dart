import 'package:flutter/material.dart';

/// Neutral bordered surface for grouping related content.
///
/// The caller owns the section's meaning and child layout. This component
/// supplies theme-aware surface chrome, border and spacing only.
class AHSectionSurface extends StatelessWidget {
  const AHSectionSurface({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 8,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(14),
  }) : assert(borderRadius >= 0),
       assert(borderWidth >= 0);

  final Widget child;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final double borderWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color:
            backgroundColor ??
            colors.surfaceContainerHighest.withValues(alpha: .28),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? colors.outlineVariant.withValues(alpha: .55),
          width: borderWidth,
        ),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}
