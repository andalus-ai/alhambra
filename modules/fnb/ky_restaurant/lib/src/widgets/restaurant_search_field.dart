import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// Restaurant compatibility facade over the shared search input.
class RestaurantSearchField extends StatefulWidget {
  const RestaurantSearchField({
    super.key,
    required this.value,
    required this.onChanged,
    this.hintText = 'Search',
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String hintText;

  @override
  State<RestaurantSearchField> createState() => _RestaurantSearchFieldState();
}

class _RestaurantSearchFieldState extends State<RestaurantSearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(covariant RestaurantSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == _controller.text) return;
    _controller.value = TextEditingValue(
      text: widget.value,
      selection: TextSelection.collapsed(offset: widget.value.length),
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
      clearTooltip: 'Clear search',
      height: 44,
    );
  }
}
