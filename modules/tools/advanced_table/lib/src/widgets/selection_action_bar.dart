import 'package:flutter/material.dart';
import '../controllers/advanced_table_controller.dart';

/// A Gmail/Notion-style contextual action bar: hidden when nothing is
/// selected, and slides/fades in with a "N selected" count plus your own
/// bulk-action buttons once `controller.selectedIds` is non-empty. Place
/// it above (or below) `AdvancedTableView` — it manages its own
/// show/hide animation, so you don't need to conditionally build it
/// yourself.
class SelectionActionBar extends StatelessWidget {
  final AdvancedTableController controller;

  /// Builds the action buttons/icons shown alongside the selection count
  /// and the built-in "clear selection" button. Receives the current
  /// selected row ids so actions can act on them.
  final List<Widget> Function(BuildContext context, Set<String> selectedIds) actionsBuilder;

  const SelectionActionBar({
    super.key,
    required this.controller,
    required this.actionsBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final selected = controller.selectedIds;
        final visible = selected.isNotEmpty;
        final scheme = Theme.of(context).colorScheme;

        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: !visible
              ? const SizedBox(width: double.infinity, height: 0)
              : AnimatedSlide(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  offset: Offset.zero,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 150),
                    opacity: 1,
                    child: Material(
                      color: scheme.inverseSurface,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: Row(
                          children: [
                            Text(
                              '${selected.length} selected',
                              style: TextStyle(
                                color: scheme.onInverseSurface,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 12),
                            ...actionsBuilder(context, selected),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Clear selection',
                              icon: Icon(Icons.close, color: scheme.onInverseSurface, size: 18),
                              onPressed: controller.clearSelection,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}
