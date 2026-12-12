import 'package:flutter/material.dart';

/// A thin draggable strip placed on a column's trailing edge.
///
/// Deliberately does **not** call [onResizeEnd] on every drag frame —
/// doing that would mean every pixel of a resize calls
/// `controller.resizeColumn()` → `notifyListeners()` → a full rebuild of
/// the header, body, and every pinned region, many times a second. For a
/// large/wide table that's a real jank source. Instead this widget
/// tracks the drag offset in purely local state (a cheap, tiny rebuild
/// scoped to just this handle) and shows a floating guide line — the
/// same "line follows the cursor, column snaps to width on release"
/// pattern Excel/Sheets use — committing the final width to the
/// controller exactly once, when the drag ends.
/// A thin draggable strip placed on a column's trailing edge (the
/// *logical* trailing edge — the caller positions this with
/// `AlignmentDirectional.centerEnd`, so in RTL it's the column's visual
/// left edge).
///
/// Deliberately does **not** call [onResizeEnd] on every drag frame —
/// doing that would mean every pixel of a resize calls
/// `controller.resizeColumn()` → `notifyListeners()` → a full rebuild of
/// the header, body, and every pinned region, many times a second. For a
/// large/wide table that's a real jank source. Instead this widget
/// tracks the drag offset in purely local state (a cheap, tiny rebuild
/// scoped to just this handle) and shows a floating guide line — the
/// same "line follows the cursor, column snaps to width on release"
/// pattern Excel/Sheets use — committing the final width to the
/// controller exactly once, when the drag ends.
class ResizableHandle extends StatefulWidget {
  final ValueChanged<double> onResizeEnd;
  final double hitWidth;

  const ResizableHandle({super.key, required this.onResizeEnd, this.hitWidth = 8});

  @override
  State<ResizableHandle> createState() => _ResizableHandleState();
}

class _ResizableHandleState extends State<ResizableHandle> {
  // Raw screen-space delta — purely for drawing the guide line under the
  // cursor, so it always tracks the pointer 1:1 regardless of direction.
  double _visualOffset = 0;

  // Semantic "grow the column by this much" delta. In LTR the handle
  // sits at the right edge, so dragging right (positive screen dx)
  // should grow the column — the two deltas match. In RTL the handle
  // sits at the left edge (it's still the *trailing* edge, just mirrored
  // visually), so dragging *left* is what grows the column — the sign
  // has to flip, or resizing in an Arabic/Hebrew layout would work
  // backwards.
  double _widthDelta = 0;

  bool _dragging = false;

  void _reset() {
    _dragging = false;
    _visualOffset = 0;
    _widthDelta = 0;
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragStart: (_) => setState(() {
          _dragging = true;
          _visualOffset = 0;
          _widthDelta = 0;
        }),
        onHorizontalDragUpdate: (details) => setState(() {
          _visualOffset += details.delta.dx;
          _widthDelta += isRtl ? -details.delta.dx : details.delta.dx;
        }),
        onHorizontalDragEnd: (_) {
          final total = _widthDelta;
          setState(_reset);
          if (total != 0) widget.onResizeEnd(total);
        },
        onHorizontalDragCancel: () => setState(_reset),
        child: SizedBox(
          width: widget.hitWidth,
          height: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Center(child: Container(width: 1, color: Colors.black12)),
              if (_dragging)
                Positioned(
                  left: widget.hitWidth / 2 - 1 + _visualOffset,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 2, color: Theme.of(context).colorScheme.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
