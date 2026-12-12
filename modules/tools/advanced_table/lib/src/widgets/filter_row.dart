import 'package:flutter/material.dart';
import '../controllers/advanced_table_controller.dart';
import '../models/sort_filter.dart';
import '../models/table_column.dart';
import '../models/table_style.dart';

/// One filter control per filterable column, laid out with the exact same
/// column widths as the header/body so everything stays pixel-aligned.
class FilterRowView extends StatelessWidget {
  final AdvancedTableController controller;
  final AdvancedTableStyle style;
  final List<TableColumnConfig>? columnsOverride;

  const FilterRowView({
    super.key,
    required this.controller,
    required this.style,
    this.columnsOverride,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final cols = columnsOverride ?? controller.columns;
        return Row(
          children: [
            for (final col in cols)
              SizedBox(
                width: controller.widthOf(col.key),
                height: 40,
                child: col.filterable
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: _buildControl(col.key, col.filterType, col.filterOptions),
                      )
                    : const SizedBox.shrink(),
              ),
          ],
        );
      },
    );
  }

  Widget _buildControl(String key, FilterType type, List<String>? options) {
    switch (type) {
      case FilterType.dropdown:
        return DropdownButtonFormField<String>(
          isDense: true,
          value: controller.filterValues[key] as String?,
          items: [
            const DropdownMenuItem(value: null, child: Text('All')),
            for (final o in options ?? const <String>[])
              DropdownMenuItem(value: o, child: Text(o)),
          ],
          onChanged: (v) => controller.setFilter(key, v),
          decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8)),
        );
      case FilterType.text:
      case FilterType.number:
      case FilterType.dateRange:
      case FilterType.custom:
        return TextFormField(
          initialValue: controller.filterValues[key] as String?,
          keyboardType: type == FilterType.number ? TextInputType.number : TextInputType.text,
          decoration: const InputDecoration(
            isDense: true,
            hintText: 'Filter…',
            contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          ),
          onChanged: (v) => controller.setFilter(key, v),
        );
    }
  }
}
