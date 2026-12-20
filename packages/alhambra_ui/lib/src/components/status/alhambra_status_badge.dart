import 'package:flutter/material.dart';

/// Domain-neutral icon status marker with an optional accessible tooltip.
class AlhambraStatusBadge extends StatelessWidget {
  const AlhambraStatusBadge({
    super.key,
    required this.icon,
    required this.color,
    this.tooltip,
    this.size = 36,
    this.iconSize = 20,
    this.backgroundOpacity = .12,
    this.borderRadius = 8,
  }) : assert(size > 0, 'size must be greater than zero.'),
       assert(iconSize > 0, 'iconSize must be greater than zero.'),
       assert(backgroundOpacity >= 0 && backgroundOpacity <= 1);

  final IconData icon;
  final Color color;
  final String? tooltip;
  final double size;
  final double iconSize;
  final double backgroundOpacity;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: backgroundOpacity),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Center(child: Icon(icon, color: color, size: iconSize)),
      ),
    );

    final label = tooltip;
    return label == null || label.isEmpty
        ? badge
        : Tooltip(message: label, child: badge);
  }
}
