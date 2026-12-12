import 'package:flutter/material.dart';

/// The two schedule item shapes supported by the Gantt timeline.
enum GanttTaskKind { task, milestone }

/// Immutable task data consumed by the Gantt timeline and its presentation
/// services.
///
/// Dates are calendar dates for display and scheduling. Callers should
/// normalize them to the relevant project calendar/time zone before creating
/// or updating a task; this value object does not perform persistence or
/// authorization.
@immutable
class GanttTask {
  const GanttTask({
    required this.id,
    required this.title,
    required this.startDate,
    required this.endDate,
    this.progress = 0,
    this.color = Colors.blue,
    this.kind = GanttTaskKind.task,
    this.subtasks = const <GanttTask>[],
    this.dependsOn,
    this.projectId,
    this.revision,
  })  : assert(id != ''),
        assert(progress >= 0 && progress <= 1);

  final String id;
  final String title;
  final DateTime startDate;
  final DateTime endDate;

  /// Completion fraction in the inclusive range 0..1.
  final double progress;
  final Color color;
  final GanttTaskKind kind;
  final List<GanttTask> subtasks;

  /// ID of the single predecessor currently supported by the UI.
  final String? dependsOn;
  final String? projectId;

  /// Opaque host-owned revision for optimistic concurrency. Null means the
  /// host has not supplied a revision; callers must not invent one.
  final String? revision;

  bool get isMilestone => kind == GanttTaskKind.milestone;

  GanttTask copyWith({
    String? id,
    String? title,
    DateTime? startDate,
    DateTime? endDate,
    double? progress,
    Color? color,
    GanttTaskKind? kind,
    List<GanttTask>? subtasks,
    String? dependsOn,
    bool clearDependency = false,
    String? projectId,
    String? revision,
  }) {
    if (clearDependency && dependsOn != null) {
      throw ArgumentError('Provide dependsOn or clearDependency, not both.');
    }
    return GanttTask(
      id: id ?? this.id,
      title: title ?? this.title,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      progress: progress ?? this.progress,
      color: color ?? this.color,
      kind: kind ?? this.kind,
      subtasks: subtasks ?? this.subtasks,
      dependsOn: clearDependency ? null : dependsOn ?? this.dependsOn,
      projectId: projectId ?? this.projectId,
      revision: revision ?? this.revision,
    );
  }
}
