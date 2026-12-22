import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// Restaurant compatibility facade over the shared neutral icon badge.
class RestaurantIconBadge extends StatelessWidget {
  const RestaurantIconBadge({
    super.key,
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
    this.iconSize = 18,
    this.padding = const EdgeInsets.all(8),
    this.borderRadius = 8,
  });

  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;
  final double iconSize;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return AHIconBadge(
      icon: icon,
      foregroundColor: foregroundColor,
      backgroundColor: backgroundColor,
      iconSize: iconSize,
      padding: padding,
      borderRadius: borderRadius,
    );
  }
}
