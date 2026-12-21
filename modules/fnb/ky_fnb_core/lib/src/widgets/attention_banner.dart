import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// @deprecated Use [AHInlineNotice] directly.
@Deprecated('Use AHInlineNotice directly.')
class FnbAttentionBanner extends StatelessWidget {
  const FnbAttentionBanner({
    super.key,
    required this.message,
    required this.color,
    this.icon = Icons.priority_high_rounded,
    this.maxLines = 1,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
  }) : assert(maxLines > 0, 'maxLines must be greater than zero.');

  final String message;
  final Color color;
  final IconData icon;
  final int maxLines;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AHInlineNotice(
      icon: icon,
      message: message,
      foregroundColor: color,
      backgroundColor: color.withValues(alpha: .1),
      borderColor: color.withValues(alpha: .2),
      padding: padding,
      messageMaxLines: maxLines,
      messageStyle: theme.textTheme.bodySmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}
