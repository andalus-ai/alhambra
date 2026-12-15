import 'gantt_schedule_activity.dart';

/// One immutable, host-authoritative slice of a schedule activity feed.
///
/// [nextCursor] is opaque to Gantt. A null cursor means the feed is complete.
class GanttScheduleActivityPage {
  GanttScheduleActivityPage({
    required List<GanttScheduleActivity> items,
    this.nextCursor,
  }) : items = List<GanttScheduleActivity>.unmodifiable(items);

  final List<GanttScheduleActivity> items;
  final String? nextCursor;

  bool get hasMore => nextCursor != null;
}
