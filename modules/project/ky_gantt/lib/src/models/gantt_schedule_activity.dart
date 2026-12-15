/// Immutable host-authored schedule activity for Gantt read-only presentation.
///
/// This is an audit/activity read model, not a command or local UI edit record.
/// The host controls event identity, actor disclosure, ordering, and access.
enum GanttScheduleActivityKind {
  taskCreated,
  taskUpdated,
  taskDeleted,
  scheduleChanged,
  dependencyChanged,
  progressChanged,
  statusChanged,
  assignmentChanged,
}

class GanttScheduleActivity {
  const GanttScheduleActivity({
    required this.eventId,
    required this.kind,
    required this.summary,
    required this.occurredAt,
    this.taskId,
    this.taskTitle,
    this.actorLabel,
  });

  /// Stable host event identity; not a Gantt-generated identifier.
  final String eventId;
  final GanttScheduleActivityKind kind;
  /// Host-authored, presentation-safe summary. Hosts should localize it.
  final String summary;
  /// Absolute event time. Hosts should return UTC timestamps.
  final DateTime occurredAt;
  final String? taskId;
  /// May be absent for deleted tasks or when disclosure is restricted.
  final String? taskTitle;
  /// Display-safe actor label; omit when the principal cannot be disclosed.
  final String? actorLabel;
}
