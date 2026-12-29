import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// Billing-owned empty-state composition using neutral Alhambra UI primitives.
///
/// The message, optional title and action remain owned by the Billing caller.
/// Surface and icon presentation inherit the active theme unless a caller
/// supplies explicit colors.
class BillingEmptyState extends StatelessWidget {
  final String message;
  final String? title;
  final IconData? icon;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? messageColor;
  final Color? iconColor;
  final Color? iconBackgroundColor;
  final double borderRadius;
  final TextAlign textAlign;
  final CrossAxisAlignment crossAxisAlignment;

  const BillingEmptyState({
    super.key,
    required this.message,
    this.title,
    this.icon,
    this.action,
    this.padding = const EdgeInsets.all(16),
    this.backgroundColor,
    this.borderColor,
    this.messageColor,
    this.iconColor,
    this.iconBackgroundColor,
    this.borderRadius = 8,
    this.textAlign = TextAlign.start,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final icon = this.icon;
    final title = this.title;

    return SizedBox(
      width: double.infinity,
      child: AHSectionSurface(
        padding: padding,
        backgroundColor: backgroundColor,
        borderColor: borderColor,
        borderRadius: borderRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: crossAxisAlignment,
          children: [
            if (icon != null) ...[
              AHIconBadge(
                icon: icon,
                size: 42,
                iconSize: 22,
                backgroundColor: iconBackgroundColor,
                foregroundColor: iconColor,
                borderRadius: 8,
              ),
              const SizedBox(height: 10),
            ],
            if (title != null) ...[
              Text(
                title,
                textAlign: textAlign,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: colors.onSurface,
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message,
              textAlign: textAlign,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: messageColor ?? colors.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.w800,
                height: 1.35,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
