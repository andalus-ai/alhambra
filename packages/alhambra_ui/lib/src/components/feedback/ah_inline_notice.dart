import 'package:flutter/material.dart';

/// Domain-neutral inline notice surface for status, attention and feedback.
///
/// Callers own domain meaning, actions and semantic color choices. This widget
/// provides consistent layout, typography defaults, surface styling and
/// optional accessibility semantics.
class AHInlineNotice extends StatelessWidget {
  const AHInlineNotice({
    super.key,
    this.icon,
    this.leading,
    this.title,
    this.message,
    this.trailing,
    this.backgroundColor,
    this.borderColor,
    this.foregroundColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    this.borderRadius = 8,
    this.leadingSpacing = 10,
    this.titleStyle,
    this.messageStyle,
    this.semanticsLabel,
    this.liveRegion = false,
    this.titleMaxLines,
    this.messageMaxLines,
    this.titleOverflow = TextOverflow.ellipsis,
    this.messageOverflow = TextOverflow.ellipsis,
  }) : assert(icon == null || leading == null, 'Use icon or leading, not both.'),
       assert(title != null || message != null),
       assert(titleMaxLines == null || titleMaxLines > 0),
       assert(messageMaxLines == null || messageMaxLines > 0),
       assert(leadingSpacing >= 0);

  final IconData? icon;
  final Widget? leading;
  final String? title;
  final String? message;
  final Widget? trailing;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? foregroundColor;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double leadingSpacing;
  final TextStyle? titleStyle;
  final TextStyle? messageStyle;
  final String? semanticsLabel;
  final bool liveRegion;
  final int? titleMaxLines;
  final int? messageMaxLines;
  final TextOverflow titleOverflow;
  final TextOverflow messageOverflow;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = foregroundColor ?? colors.onSurfaceVariant;
    final leadingWidget =
        leading ?? (icon == null ? null : Icon(icon, color: foreground));

    final surface = DecoratedBox(
      decoration: BoxDecoration(
        color:
            backgroundColor ??
            colors.surfaceContainerHighest.withValues(alpha: .4),
        borderRadius: BorderRadius.circular(borderRadius),
        border: borderColor == null ? null : Border.all(color: borderColor!),
      ),
      child: Padding(
        padding: padding,
        child: Row(
          crossAxisAlignment: title == null
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            if (leadingWidget != null) ...[
              leadingWidget,
              SizedBox(width: leadingSpacing),
            ],
            Expanded(
              child: _AHInlineNoticeCopy(
                title: title,
                message: message,
                foregroundColor: foreground,
                titleStyle: titleStyle,
                messageStyle: messageStyle,
                titleMaxLines: titleMaxLines,
                messageMaxLines: messageMaxLines,
                titleOverflow: titleOverflow,
                messageOverflow: messageOverflow,
                semanticsLabel: liveRegion ? null : semanticsLabel,
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );

    final label = semanticsLabel;
    if (liveRegion || label != null) {
      return Semantics(
        container: true,
        liveRegion: liveRegion,
        label: liveRegion ? label : null,
        child: surface,
      );
    }
    return surface;
  }
}

class _AHInlineNoticeCopy extends StatelessWidget {
  const _AHInlineNoticeCopy({
    required this.foregroundColor,
    required this.titleOverflow,
    required this.messageOverflow,
    this.title,
    this.message,
    this.titleStyle,
    this.messageStyle,
    this.titleMaxLines,
    this.messageMaxLines,
    this.semanticsLabel,
  });

  final String? title;
  final String? message;
  final Color foregroundColor;
  final TextStyle? titleStyle;
  final TextStyle? messageStyle;
  final int? titleMaxLines;
  final int? messageMaxLines;
  final TextOverflow titleOverflow;
  final TextOverflow messageOverflow;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = this.title;
    final message = this.message;
    final copy = _buildCopy(theme, title, message);

    final label = semanticsLabel;
    if (label == null) return copy;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      child: copy,
    );
  }

  Widget _buildCopy(ThemeData theme, String? title, String? message) {
    if (title == null) {
      return Text(
        message!,
        maxLines: messageMaxLines,
        overflow: messageOverflow,
        style:
            messageStyle ??
            theme.textTheme.bodySmall?.copyWith(color: foregroundColor),
      );
    }

    if (message == null) {
      return Text(
        title,
        maxLines: titleMaxLines,
        overflow: titleOverflow,
        style:
            titleStyle ??
            theme.textTheme.labelLarge?.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w900,
            ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: titleMaxLines,
          overflow: titleOverflow,
          style:
              titleStyle ??
              theme.textTheme.labelLarge?.copyWith(
                color: foregroundColor,
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          message,
          maxLines: messageMaxLines,
          overflow: messageOverflow,
          style:
              messageStyle ??
              theme.textTheme.bodySmall?.copyWith(color: foregroundColor),
        ),
      ],
    );
  }
}
