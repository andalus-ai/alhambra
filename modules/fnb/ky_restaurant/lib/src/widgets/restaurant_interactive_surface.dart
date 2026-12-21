import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// @deprecated Use [AHInteractiveSurface] directly.
///
/// Preserved for existing package consumers during the migration.
@Deprecated('Use AHInteractiveSurface directly.')
class RestaurantInteractiveSurface extends StatelessWidget {
  const RestaurantInteractiveSurface({
    super.key,
    required this.child,
    required this.backgroundColor,
    required this.borderColor,
    this.selectedBorderColor,
    this.borderRadius = 8,
    this.borderWidth = 1,
    this.selectedBorderWidth = 1.4,
    this.isSelected = false,
    this.tooltip,
    this.onPressed,
  });

  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final Color? selectedBorderColor;
  final double borderRadius;
  final double borderWidth;
  final double selectedBorderWidth;
  final bool isSelected;
  final String? tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => AHInteractiveSurface(
    backgroundColor: backgroundColor,
    borderColor: borderColor,
    selectedBorderColor: selectedBorderColor,
    borderRadius: borderRadius,
    borderWidth: borderWidth,
    selectedBorderWidth: selectedBorderWidth,
    isSelected: isSelected,
    tooltip: tooltip,
    onPressed: onPressed,
    child: child,
  );
}
