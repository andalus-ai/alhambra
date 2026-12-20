import 'package:flutter/material.dart';

/// Shared search input presentation for capability-owned search workflows.
///
/// The caller owns the controller, query state, search execution, debounce,
/// localization and result handling. This widget only renders and clears input.
class AHSearchField extends StatelessWidget {
  const AHSearchField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.hintText = 'Search…',
    this.clearTooltip = 'Clear search',
    this.width,
    this.height,
    this.borderRadius = 8,
    this.fillColor,
    this.prefixIcon,
    this.trailing,
    this.focusNode,
    this.textInputAction = TextInputAction.search,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.showClearButton = true,
    this.isDense = true,
    this.contentPadding = const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 10,
    ),
  }) : assert(width == null || width >= 0),
       assert(height == null || height >= 0),
       assert(borderRadius >= 0);

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final String hintText;
  final String clearTooltip;
  final double? width;
  final double? height;
  final double borderRadius;
  final Color? fillColor;
  final Widget? prefixIcon;
  final Widget? trailing;
  final FocusNode? focusNode;
  final TextInputAction textInputAction;
  final bool autofocus;
  final bool enabled;
  final bool readOnly;
  final bool showClearButton;
  final bool isDense;
  final EdgeInsetsGeometry contentPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final radius = BorderRadius.circular(borderRadius);

    return SizedBox(
      width: width,
      height: height,
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, child) {
          final hasQuery = value.text.trim().isNotEmpty;
          final suffix = trailing ??
              (showClearButton && hasQuery
                  ? IconButton(
                      tooltip: clearTooltip,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                        onClear?.call();
                      },
                    )
                  : null);

          return TextField(
            controller: controller,
            focusNode: focusNode,
            autofocus: autofocus,
            enabled: enabled,
            readOnly: readOnly,
            textInputAction: textInputAction,
            textAlignVertical: TextAlignVertical.center,
            onChanged: onChanged,
            onSubmitted: onSubmitted,
            decoration: InputDecoration(
              hintText: hintText,
              prefixIcon: prefixIcon ?? const Icon(Icons.search_rounded),
              suffixIcon: suffix,
              filled: true,
              fillColor: fillColor ??
                  colors.surfaceContainerHighest.withValues(alpha: .32),
              isDense: isDense,
              contentPadding: contentPadding,
              border: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: colors.primary, width: 1.5),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: radius,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
            ),
          );
        },
      ),
    );
  }
}
