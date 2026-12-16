import 'gantt_schedule_activity.dart';

/// Consistency guarantee provided by the host for a paginated activity feed.
enum GanttScheduleActivityConsistency {
  /// Every page belongs to one immutable host snapshot.
  snapshotConsistent,

  /// Pages are evaluated against a changing feed; concurrent writes may affect
  /// which events appear on later pages. Hosts should use keyset cursors.
  bestEffort,
}

/// One immutable, host-authoritative slice of a schedule activity feed.
///
/// [nextCursor] is opaque to Gantt. A null cursor means the feed is complete.
/// Snapshot-consistent pages must carry the same non-empty [snapshotId].
class GanttScheduleActivityPage {
  GanttScheduleActivityPage({
    required List<GanttScheduleActivity> items,
    this.nextCursor,
    this.consistency = GanttScheduleActivityConsistency.bestEffort,
    this.snapshotId,
  }) : items = List<GanttScheduleActivity>.unmodifiable(items);

  final List<GanttScheduleActivity> items;
  final String? nextCursor;
  final GanttScheduleActivityConsistency consistency;

  /// Opaque identity of the immutable read snapshot. Required when
  /// [consistency] is [GanttScheduleActivityConsistency.snapshotConsistent].
  final String? snapshotId;

  bool get hasMore => nextCursor != null;
}
