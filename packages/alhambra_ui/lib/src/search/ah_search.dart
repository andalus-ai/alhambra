import 'package:flutter/material.dart';

import 'ah_search_field.dart';
import 'ah_search_query.dart';

/// Presentation mode for [AHSearch].
enum AHSearchMode {
  /// Renders only the keyword search field.
  simple,

  /// Adds an optional, expandable advanced-filter region.
  advanced,
}

/// Builds the host-owned advanced filter controls for [AHSearch].
///
/// The builder receives the current query and a callback. It should update
/// only the query parts it owns and leave execution/validation to the host.
typedef AHSearchFilterBuilder = Widget Function(
  BuildContext context,
  AHSearchQuery query,
  ValueChanged<AHSearchQuery> onQueryChanged,
);

/// Reusable search composition for simple and advanced search experiences.
///
/// [AHSearchField] remains the atomic input. This composite adds an optional
/// advanced-filter disclosure while keeping query state and search execution
/// caller-owned. The widget does not fetch results or apply domain policy.
class AHSearch extends StatefulWidget {
  const AHSearch({
    super.key,
    required this.controller,
    required this.query,
    required this.onQueryChanged,
    this.onSubmitted,
    this.mode = AHSearchMode.simple,
    this.advancedFilterBuilder,
    this.advancedLabel = 'Advanced filters',
    this.collapseAdvancedLabel = 'Hide filters',
    this.hintText = 'Search…',
    this.clearTooltip = 'Clear search',
    this.initiallyShowAdvanced = false,
    this.autofocus = false,
    this.enabled = true,
    this.onAdvancedVisibilityChanged,
  });

  /// Caller-owned text controller. The caller must dispose it.
  final TextEditingController controller;

  /// Current controlled query value.
  final AHSearchQuery query;

  /// Receives query changes; no search is executed automatically.
  final ValueChanged<AHSearchQuery> onQueryChanged;

  /// Called when the user submits the current query.
  final ValueChanged<AHSearchQuery>? onSubmitted;

  final AHSearchMode mode;
  final AHSearchFilterBuilder? advancedFilterBuilder;
  final String advancedLabel;
  final String collapseAdvancedLabel;
  final String hintText;
  final String clearTooltip;
  final bool initiallyShowAdvanced;
  final bool autofocus;
  final bool enabled;
  final ValueChanged<bool>? onAdvancedVisibilityChanged;

  @override
  State<AHSearch> createState() => _AHSearchState();
}

class _AHSearchState extends State<AHSearch> {
  late bool _showAdvanced = widget.initiallyShowAdvanced;

  bool get _canShowAdvanced =>
      widget.mode == AHSearchMode.advanced &&
      widget.advancedFilterBuilder != null;

  @override
  void didUpdateWidget(covariant AHSearch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mode != widget.mode ||
        oldWidget.advancedFilterBuilder != widget.advancedFilterBuilder) {
      if (!_canShowAdvanced && _showAdvanced) {
        _showAdvanced = false;
      }
    }
  }

  void _setAdvancedVisibility(bool visible) {
    if (_showAdvanced == visible) return;
    setState(() => _showAdvanced = visible);
    widget.onAdvancedVisibilityChanged?.call(visible);
  }

  void _updateText(String value) {
    widget.onQueryChanged(widget.query.copyWith(text: value, page: 1));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: AHSearchField(
                controller: widget.controller,
                hintText: widget.hintText,
                clearTooltip: widget.clearTooltip,
                enabled: widget.enabled,
                autofocus: widget.autofocus,
                onChanged: _updateText,
                onSubmitted: (_) => widget.onSubmitted?.call(
                  widget.query.copyWith(text: widget.controller.text, page: 1),
                ),
              ),
            ),
            if (_canShowAdvanced) ...[
              const SizedBox(width: 8),
              IconButton(
                tooltip: _showAdvanced
                    ? widget.collapseAdvancedLabel
                    : widget.advancedLabel,
                onPressed: widget.enabled
                    ? () => _setAdvancedVisibility(!_showAdvanced)
                    : null,
                icon: Icon(
                  _showAdvanced
                      ? Icons.tune_rounded
                      : Icons.filter_list_rounded,
                ),
              ),
            ],
          ],
        ),
        if (_canShowAdvanced && _showAdvanced) ...[
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: widget.advancedFilterBuilder!(
                context,
                widget.query,
                widget.onQueryChanged,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
