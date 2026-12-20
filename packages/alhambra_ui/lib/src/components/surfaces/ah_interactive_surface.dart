import 'package:flutter/material.dart';

/// Neutral selectable/tappable surface with consistent focus and ink behavior.
///
/// Domain-specific selection meaning and callbacks stay with the caller.
class AHInteractiveSurface extends StatelessWidget {
  const AHInteractiveSurface({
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
  }) : assert(borderRadius >= 0),
       assert(borderWidth >= 0),
       assert(selectedBorderWidth >= 0);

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
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);
    final surface = Semantics(
      button: onPressed != null,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: radius,
              border: Border.all(
                color: isSelected
                    ? selectedBorderColor ?? colors.primary
                    : borderColor,
                width: isSelected ? selectedBorderWidth : borderWidth,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );

    final tooltipMessage = tooltip?.trim();
    if (tooltipMessage == null || tooltipMessage.isEmpty) return surface;
    return Tooltip(message: tooltipMessage, child: surface);
  }
}
