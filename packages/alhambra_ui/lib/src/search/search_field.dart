import 'package:flutter/material.dart';

import 'ah_search_field.dart';

/// Backwards-compatible search field.
///
/// Prefer [AHSearchField] for new code. This adapter retains the original
/// internally-managed controller API for existing callers.
@Deprecated('Use AHSearchField with a caller-owned TextEditingController.')
class SearchField extends StatefulWidget {
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final String hintText;
  final String initialValue;

  const SearchField({
    super.key,
    required this.onChanged,
    this.onSubmitted,
    this.hintText = 'Search…',
    this.initialValue = '',
  });

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue == widget.initialValue ||
        _controller.text == widget.initialValue) {
      return;
    }
    _controller.value = TextEditingValue(
      text: widget.initialValue,
      selection: TextSelection.collapsed(offset: widget.initialValue.length),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AHSearchField(
      controller: _controller,
      hintText: widget.hintText,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
    );
  }
}
