import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// Restaurant compatibility facade over the neutral shared section header.
class RestaurantSectionHeader extends StatelessWidget {
  const RestaurantSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.iconSize = 18,
    this.subtitle,
    this.trailingLabel,
    this.trailing,
    this.titleStyle,
    this.subtitleStyle,
    this.trailingStyle,
  }) : assert(
         trailing == null || trailingLabel == null,
         'Use trailing or trailingLabel, not both.',
       );

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final double iconSize;
  final String? subtitle;
  final String? trailingLabel;
  final Widget? trailing;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final TextStyle? trailingStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final effectiveTrailing = trailing ??
        (trailingLabel == null
            ? null
            : Text(
                trailingLabel!,
                style: trailingStyle ??
                    theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w800,
                    ),
              ));

    return AHSectionHeader(
      title: title,
      leading: icon == null
          ? null
          : Icon(
              icon,
              color: iconColor ?? colors.onSurfaceVariant,
              size: iconSize,
            ),
      subtitle: subtitle,
      trailing: effectiveTrailing,
      titleStyle: titleStyle ??
          theme.textTheme.labelLarge?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w900,
          ),
      subtitleStyle: subtitleStyle ??
          theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
      trailingStyle: trailingStyle ??
          theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w800,
          ),
    );
  }
}
