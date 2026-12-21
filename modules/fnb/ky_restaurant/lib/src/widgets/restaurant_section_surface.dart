import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// @deprecated Use [AHSectionSurface] directly.
///
/// Preserved for existing package consumers during the migration.
@Deprecated('Use AHSectionSurface directly.')
class RestaurantSectionSurface extends StatelessWidget {
  const RestaurantSectionSurface({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 8,
    this.borderWidth = 1,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final double borderWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => AHSectionSurface(
    backgroundColor: backgroundColor,
    borderColor: borderColor,
    borderRadius: borderRadius,
    borderWidth: borderWidth,
    padding: padding,
    child: child,
  );
}
