import 'package:flutter/material.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:ky_gantt/ky_gantt.dart' show GanttTask, GanttTaskKind;

/// Presentation-only timeline scale; not a persisted schedule concept.
enum ViewMode { day, week, month, quarter }

/// Ephemeral viewport range shared by chart and dashboard presentation.
final dateRangeProvider = StateProvider<DateTimeRange>((ref) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return DateTimeRange(
    start: today.subtract(const Duration(days: 7)),
    end: today.add(const Duration(days: 30)),
  );
});

/// Current task selection in the Gantt presentation.
final selectedTaskProvider = StateProvider<String?>((ref) => null);

/// Local search text; the host remains authoritative for schedule data.
final searchQueryProvider = StateProvider<String>((ref) => '');

/// Ephemeral chart zoom factor.
final zoomLevelProvider = StateProvider<double>((ref) => 1);

/// Ephemeral chart time scale.
final viewModeProvider = StateProvider<ViewMode>((ref) => ViewMode.week);

enum GanttTaskEditKind {
  details,
  progress,
  taskType,
  startDate,
  endDate,
  milestoneDate,
  dependency,
  undo,
}

class GanttTaskEditActivity {
  const GanttTaskEditActivity({
    required this.taskId,
    required this.taskTitle,
    required this.kind,
    required this.label,
    required this.timestamp,
  });

  final String taskId;
  final String taskTitle;
  final GanttTaskEditKind kind;
  final String label;
  final DateTime timestamp;
}

