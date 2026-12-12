import 'package:flutter/material.dart';
import '../models/table_row_data.dart';

typedef ContextMenuBuilder = List<PopupMenuEntry<VoidCallback>> Function(
    BuildContext context, TableRowData row);

/// Wraps row content with secondary-click (desktop) / long-press (touch)
/// handling that opens a caller-supplied context menu. Fully optional —
/// pass null `menuBuilder` from the parent to disable entirely.
class ContextMenuRegion extends StatelessWidget {
  final Widget child;
  final TableRowData row;
  final ContextMenuBuilder? menuBuilder;

  const ContextMenuRegion({
    super.key,
    required this.child,
    required this.row,
    required this.menuBuilder,
  });

  Future<void> _open(BuildContext context, Offset globalPosition) async {
    final builder = menuBuilder;
    if (builder == null) return;
    final entries = builder(context, row);
    if (entries.isEmpty) return;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final selected = await showMenu<VoidCallback>(
      context: context,
      position: RelativeRect.fromRect(
        globalPosition & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: entries,
    );
    selected?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (menuBuilder == null) return child;
    return GestureDetector(
      onSecondaryTapDown: (d) => _open(context, d.globalPosition),
      onLongPressStart: (d) => _open(context, d.globalPosition),
      child: child,
    );
  }
}
