import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_gantt/ky_gantt.dart';

import '../services/gantt_activity_time_service.dart';

/// Displays the host-authoritative activity feed for one project.
///
/// This widget deliberately does not read the legacy local edit history. The
/// host reader must enforce tenant, workspace, principal, and project access.
class GanttScheduleActivityPanel extends ConsumerWidget {
  const GanttScheduleActivityPanel({
    required this.projectId,
    this.selectedTaskId,
    this.onTaskSelected,
    super.key,
  });

  final String projectId;
  final String? selectedTaskId;
  final ValueChanged<String>? onTaskSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(ganttHostScheduleActivityProvider(projectId));
    return activity.when(
      loading: () => const _ActivityState(
        icon: Icons.hourglass_top_rounded,
        message: 'Loading schedule activity…',
        showProgress: true,
      ),
      error: (error, _) => _ActivityUnavailable(
        error: error,
        onRetry: () => ref.invalidate(
          ganttHostScheduleActivityProvider(projectId),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const _ActivityState(
            icon: Icons.history_rounded,
            message: 'No schedule activity yet',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Schedule activity',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final item in items)
              ListTile(
                key: ValueKey('gantt-activity-${item.eventId}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(_iconFor(item.kind)),
                title: Text(item.summary, maxLines: 2,
                    overflow: TextOverflow.ellipsis),
                subtitle: Text([
                  if (item.taskTitle?.isNotEmpty == true) item.taskTitle!,
                  if (item.actorLabel?.isNotEmpty == true) item.actorLabel!,
                  ganttActivityTimeLabel(item.occurredAt.toLocal()),
                ].join(' · ')),
                selected: item.taskId != null && item.taskId == selectedTaskId,
                onTap: item.taskId == null || onTaskSelected == null
                    ? null
                    : () => onTaskSelected!(item.taskId!),
              ),
          ],
        );
      },
    );
  }

  IconData _iconFor(GanttScheduleActivityKind kind) => switch (kind) {
    GanttScheduleActivityKind.taskCreated => Icons.add_task_rounded,
    GanttScheduleActivityKind.taskUpdated => Icons.edit_note_rounded,
    GanttScheduleActivityKind.taskDeleted => Icons.delete_outline_rounded,
    GanttScheduleActivityKind.scheduleChanged => Icons.event_repeat_rounded,
    GanttScheduleActivityKind.dependencyChanged => Icons.link_rounded,
    GanttScheduleActivityKind.progressChanged => Icons.trending_up_rounded,
    GanttScheduleActivityKind.statusChanged => Icons.flag_outlined,
    GanttScheduleActivityKind.assignmentChanged => Icons.people_alt_outlined,
  };
}

class _ActivityUnavailable extends StatelessWidget {
  const _ActivityUnavailable({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final unavailable = error is GanttScheduleActivityUnavailableException;
    return _ActivityState(
      icon: Icons.cloud_off_outlined,
      message: unavailable
          ? 'Schedule activity is not configured by the host'
          : 'Could not load schedule activity',
      detail: unavailable
          ? 'Connect a GanttScheduleActivityReader to show the project activity feed.'
          : null,
      action: TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Retry'),
      ),
    );
  }
}

class _ActivityState extends StatelessWidget {
  const _ActivityState({
    required this.icon,
    required this.message,
    this.detail,
    this.action,
    this.showProgress = false,
  });

  final IconData icon;
  final String message;
  final String? detail;
  final Widget? action;
  final bool showProgress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(child: Text(message, style: theme.textTheme.bodyMedium)),
          ]),
          if (showProgress) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (detail != null) ...[
            const SizedBox(height: 4),
            Text(detail!, style: theme.textTheme.bodySmall),
          ],
          if (action != null) action!,
        ],
      ),
    );
  }
}
