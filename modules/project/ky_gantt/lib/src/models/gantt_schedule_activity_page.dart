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

/// Optional extension implemented by hosts that support cursor pagination.
///
/// Keep [GanttScheduleActivityReader] for non-paginated integrations. Gantt
/// adapts those readers to a single page; requesting a later page requires
/// this interface. Cursors are opaque, scope-bound host tokens.
abstract interface class GanttScheduleActivityPageReader
    implements GanttScheduleActivityReader {
  Future<GanttScheduleActivityPage> readActivityPage({
    required String projectId,
    String? cursor,
    int limit = 20,
  });
}
