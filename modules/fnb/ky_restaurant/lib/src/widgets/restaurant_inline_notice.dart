import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// @deprecated Use [AHInlineNotice] directly.
///
/// Preserved for existing package consumers during the migration.
@Deprecated('Use AHInlineNotice directly.')
class RestaurantInlineNotice extends StatelessWidget {
  const RestaurantInlineNotice({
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
  }) : assert(icon == null || leading == null, 'Use icon or leading, not both.'),
       assert(title != null || message != null);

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

  @override
  Widget build(BuildContext context) => AHInlineNotice(
    icon: icon,
    leading: leading,
    title: title,
    message: message,
    trailing: trailing,
    backgroundColor: backgroundColor,
    borderColor: borderColor,
    foregroundColor: foregroundColor,
    padding: padding,
    borderRadius: borderRadius,
    leadingSpacing: leadingSpacing,
    titleStyle: titleStyle,
    messageStyle: messageStyle,
    semanticsLabel: semanticsLabel,
  );
}
