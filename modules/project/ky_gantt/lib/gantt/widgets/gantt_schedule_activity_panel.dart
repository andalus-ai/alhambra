import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_gantt/ky_gantt.dart';

import '../services/gantt_activity_time_service.dart';

/// Displays the host-authoritative activity feed for one project.
///
/// Older pages are appended without replacing the visible snapshot. Cursors
/// are host-owned and opaque; this widget only passes them back unchanged.
class GanttScheduleActivityPanel extends ConsumerStatefulWidget {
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
  ConsumerState<GanttScheduleActivityPanel> createState() =>
      _GanttScheduleActivityPanelState();
}

class _GanttScheduleActivityPanelState
    extends ConsumerState<GanttScheduleActivityPanel> {
  final List<GanttScheduleActivity> _olderItems = [];
  final Set<String> _usedCursors = {};
  String? _nextCursor;
  bool _hasLoadedPage = false;
  bool _loadingMore = false;
  Object? _loadMoreError;
  int _generation = 0;

  @override
  void didUpdateWidget(covariant GanttScheduleActivityPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.projectId != widget.projectId) _resetPages();
  }

  void _resetPages() {
    _generation++;
    _olderItems.clear();
    _usedCursors.clear();
    _nextCursor = null;
    _hasLoadedPage = false;
    _loadingMore = false;
    _loadMoreError = null;
  }

  Future<void> _refresh() async {
    setState(_resetPages);
    ref.invalidate(
      ganttHostScheduleActivityPageProvider((projectId, null)),
    );
  }

  Future<void> _loadMore(String cursor) async {
    if (_loadingMore || _usedCursors.contains(cursor)) return;
    final generation = _generation;
    final projectId = widget.projectId;
    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    try {
      final page = await ref.read(
        ganttHostScheduleActivityPageProvider((projectId, cursor)).future,
      );
      final existingIds = {
        ..._olderItems.map((item) => item.eventId),
      };
      // The first page is supplied separately by the provider; compare against
      // the currently rendered feed before accepting an older page.
      final firstPage = ref.read(
        ganttHostScheduleActivityPageProvider((projectId, null)),
      ).valueOrNull;
      final visible = [...?firstPage?.items, ..._olderItems];
      for (final item in page.items) {
        if (!existingIds.add(item.eventId) ||
            visible.any((current) => current.eventId == item.eventId)) {
          throw GanttScheduleActivityContractException(
            'duplicate event ID across activity pages: ${item.eventId}',
          );
        }
      }
      if (firstPage != null &&
          page.consistency != firstPage.consistency) {
        throw const GanttScheduleActivityContractException(
          'activity page consistency mode changed within one feed',
        );
      }
      if (firstPage?.consistency ==
              GanttScheduleActivityConsistency.snapshotConsistent &&
          page.snapshotId != firstPage?.snapshotId) {
        throw const GanttScheduleActivityContractException(
          'snapshot-consistent activity pages must share the first page snapshot ID',
        );
      }
      if (visible.isNotEmpty &&
          page.items.isNotEmpty &&
          page.items.first.occurredAt.isAfter(visible.last.occurredAt)) {
        throw const GanttScheduleActivityContractException(
          'activity pages must preserve newest-first ordering across page boundaries',
        );
      }
      if (!mounted || generation != _generation) return;
      if (page.nextCursor != null &&
          (_usedCursors.contains(page.nextCursor) || page.nextCursor == cursor)) {
        throw const GanttScheduleActivityContractException(
          'activity pagination cursor cycle detected',
        );
      }
      setState(() {
        _usedCursors.add(cursor);
        _olderItems.addAll(page.items);
        _nextCursor = page.nextCursor;
        _hasLoadedPage = true;
      });
    } catch (error) {
      if (mounted) {
        ref.invalidate(
          ganttHostScheduleActivityPageProvider((projectId, cursor)),
        );
        if (generation == _generation) {
          setState(() => _loadMoreError = error);
        }
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = ref.watch(
      ganttHostScheduleActivityPageProvider((widget.projectId, null)),
    );
    return activity.when(
      loading: () => const _ActivityState(
        icon: Icons.hourglass_top_rounded,
        message: 'Loading schedule activity…',
        showProgress: true,
      ),
      error: (error, _) => _ActivityUnavailable(
        error: error,
        onRetry: _refresh,
      ),
      data: (page) {
        final items = [...page.items, ..._olderItems];
        final cursor = _hasLoadedPage ? _nextCursor : page.nextCursor;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Schedule activity',
                      style: Theme.of(context).textTheme.titleSmall),
                ),
                IconButton(
                  tooltip: 'Refresh activity',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            if (items.isEmpty)
              const _ActivityState(
                icon: Icons.history_rounded,
                message: 'No schedule activity yet',
              )
            else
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
                  selected: item.taskId != null &&
                      item.taskId == widget.selectedTaskId,
                  onTap: item.taskId == null || widget.onTaskSelected == null
                      ? null
                      : () => widget.onTaskSelected!(item.taskId!),
                ),
            if (_loadMoreError != null) ...[
              const SizedBox(height: 8),
              Text(
                _loadMoreError is GanttScheduleActivityCursorExpiredException
                    ? 'This activity page has expired.'
                    : _loadMoreError is GanttScheduleActivityAccessDeniedException
                        ? 'Access to this activity feed has changed.'
                        : 'Could not load older activity',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_loadMoreError is GanttScheduleActivityCursorExpiredException ||
                  _loadMoreError is GanttScheduleActivityAccessDeniedException)
                TextButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Refresh activity feed'),
                )
              else
                TextButton.icon(
                  onPressed: cursor == null ? null : () => _loadMore(cursor),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry loading older activity'),
                ),
            ],
            if (cursor != null &&
                _loadMoreError is! GanttScheduleActivityCursorExpiredException &&
                _loadMoreError is! GanttScheduleActivityAccessDeniedException)
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: _loadingMore ? null : () => _loadMore(cursor),
                  child: _loadingMore
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Load older activity'),
                ),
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
    final accessDenied = error is GanttScheduleActivityAccessDeniedException;
    return _ActivityState(
      icon: Icons.cloud_off_outlined,
      message: unavailable
          ? 'Schedule activity is not configured by the host'
          : accessDenied
              ? 'Access to schedule activity is not authorized'
              : 'Could not load schedule activity',
      detail: unavailable
          ? 'Connect a GanttScheduleActivityReader to show the project activity feed.'
          : accessDenied
              ? 'Refresh the host session or permissions before trying again.'
              : error is GanttScheduleActivityPaginationUnavailableException
                  ? 'The host activity reader does not support older pages.'
                  : null,
      action: TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: Text(accessDenied ? 'Refresh activity feed' : 'Retry'),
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
