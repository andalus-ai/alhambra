import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:ky_fnb_core/ky_fnb_core.dart';

import '../models/kitchen_station_board.dart';

/// Renders reusable kitchen station pressure filters with live board counts.
class KitchenStationFilterBar extends StatelessWidget {
  const KitchenStationFilterBar({
    super.key,
    required this.board,
    required this.selectedFilter,
    required this.onChanged,
  });

  final KitchenStationBoard board;
  final FnbKitchenStationFilter selectedFilter;
  final ValueChanged<FnbKitchenStationFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final filter in FnbKitchenStationFilter.values)
          AHFilterChip(
            selected: filter == selectedFilter,
            label: filter.label,
            count: _countFor(filter),
            onSelected: (_) => onChanged(filter),
          ),
      ],
    );
  }

  int _countFor(FnbKitchenStationFilter filter) {
    return board.filteredLoads(filter).length;
  }
}
