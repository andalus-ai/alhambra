import 'package:flutter/material.dart';

/// Presentation-only identity marker for a person associated with a task.
@immutable
class KyGanttTaskAvatar {
  const KyGanttTaskAvatar({
    required this.id,
    required this.label,
    required this.initials,
    required this.tooltip,
    required this.color,
  });

  final String id;
  final String label;
  final String initials;
  final String tooltip;
  final Color color;
}
