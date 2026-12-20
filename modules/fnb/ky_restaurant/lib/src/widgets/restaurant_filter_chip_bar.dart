import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

class RestaurantFilterChipOption<T> {
  const RestaurantFilterChipOption({
    required this.value,
    required this.label,
    required this.count,
  });

  final T value;
  final String label;
  final int count;
}

/// F&B adapter that keeps filter values and state in the Restaurant module.
class RestaurantFilterChipBar<T> extends StatelessWidget {
  const RestaurantFilterChipBar({
    super.key,
    required this.options,
    required this.selectedValue,
    required this.onChanged,
  });

  final List<RestaurantFilterChipOption<T>> options;
  final T selectedValue;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          AHFilterChip(
            selected: option.value == selectedValue,
            label: option.label,
            count: option.count,
            onSelected: (_) => onChanged(option.value),
          ),
      ],
    );
  }
}
