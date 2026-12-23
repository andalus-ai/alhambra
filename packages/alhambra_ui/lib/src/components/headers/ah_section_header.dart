import 'package:flutter/material.dart';

/// Neutral compact section heading for capability-owned surfaces.
///
/// The consumer supplies semantic labels, leading content, trailing controls,
/// and any domain-specific text styles. This widget only arranges presentation.
class AHSectionHeader extends StatelessWidget {
  const AHSectionHeader({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.trailing,
    this.titleStyle,
    this.subtitleStyle,
    this.trailingStyle,
    this.titleMaxLines = 1,
    this.subtitleMaxLines = 2,
    this.leadingSpacing = 8,
    this.trailingSpacing = 8,
  }) : assert(titleMaxLines > 0),
       assert(subtitleMaxLines > 0),
       assert(leadingSpacing >= 0),
       assert(trailingSpacing >= 0);

  final String title;
  final Widget? leading;
  final String? subtitle;
  final Widget? trailing;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final TextStyle? trailingStyle;
  final int titleMaxLines;
  final int subtitleMaxLines;
  final double leadingSpacing;
  final double trailingSpacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: subtitle == null
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        if (leading != null) ...[
          leading!,
          SizedBox(width: leadingSpacing),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: titleMaxLines,
                overflow: TextOverflow.ellipsis,
                style: titleStyle ??
                    theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: subtitleMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: subtitleStyle ??
                      theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: trailingSpacing),
          DefaultTextStyle(
            style: trailingStyle ??
                theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                ) ??
                const TextStyle(),
            child: trailing!,
          ),
        ],
      ],
    );
  }
}
