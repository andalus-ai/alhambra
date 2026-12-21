import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// @deprecated Use [AHStatusBadge] directly.
@Deprecated('Use AHStatusBadge directly.')
class FnbStatusBadge extends StatelessWidget {
  const FnbStatusBadge({
    super.key,
    required this.icon,
    required this.color,
    this.tooltip,
    this.size = 36,
    this.iconSize = 20,
    this.backgroundAlpha = .12,
    this.borderRadius = 8,
  }) : assert(size > 0, 'size must be greater than zero.'),
       assert(iconSize > 0, 'iconSize must be greater than zero.');

  final IconData icon;
  final Color color;
  final String? tooltip;
  final double size;
  final double iconSize;
  final double backgroundAlpha;
  final double borderRadius;

  @override
  Widget build(BuildContext context) => AHStatusBadge(
    icon: icon,
    color: color,
    tooltip: tooltip,
    size: size,
    iconSize: iconSize,
    backgroundOpacity: backgroundAlpha,
    borderRadius: borderRadius,
  );
}
