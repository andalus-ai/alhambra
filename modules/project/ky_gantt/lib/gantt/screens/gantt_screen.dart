import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ky_gantt/ky_gantt.dart' as ky;

import '../states/gantt_workspace_state.dart' as gantt;
import '../services/gantt_chart_control_intent_service.dart';
import '../services/gantt_chart_route_focus_intent_service.dart';
import '../services/gantt_chart_screen_presentation_service.dart';
import '../services/gantt_chart_task_focus_intent_service.dart';
import '../services/gantt_chart_timeline_focus_intent_service.dart';
import '../services/gantt_task_avatar_service.dart';
import '../services/gantt_task_date_range_validation_service.dart';
import '../services/gantt_task_inspector_action_service.dart';
import '../services/gantt_task_navigation_service.dart';
import '../services/gantt_timeline_range_preset_service.dart';
import '../states/gantt_filter_provider.dart';
import '../states/gantt_chart_preferences_provider.dart';
import '../states/gantt_timeline_range_preset_provider.dart';
import '../widgets/gantt_chart_screen_actions.dart';
import '../widgets/gantt_chart_screen_shell.dart';
import '../widgets/gantt_chart_screen_task_overlay_layer.dart';
import '../widgets/gantt_chart_screen_workspace.dart';
import '../widgets/gantt_chart_view_settings_dialog.dart';
import '../widgets/gantt_task_inspector_actions.dart';

/// Full-screen interactive Gantt chart workspace for project schedules.
class GanttChartScreen extends ConsumerStatefulWidget {
  const GanttChartScreen({
    this.initialProjectId,
    this.initialTaskId,
    super.key,
  });

  static const emptyClearFiltersButtonKey =
      GanttChartScreenWorkspace.emptyClearFiltersButtonKey;

  final String? initialProjectId;
  final String? initialTaskId;

  @override
  ConsumerState<GanttChartScreen> createState() => _GanttChartScreenState();
}

/// Coordinates full-screen Gantt state, filters, selection, and edit feedback.
class _GanttChartScreenState extends ConsumerState<GanttChartScreen> {
  static const _taskAvatarService = GanttTaskAvatarService();
  static const _dateRangeValidationService =
      GanttTaskDateRangeValidationService();
  static const _scheduleCommandFactory = GanttScheduleCommandFactory();
  static const _presentationService = GanttChartScreenPresentationService();
  static const _controlIntentService = GanttChartControlIntentService();
  static const _controlIntentDispatcher = GanttChartControlIntentDispatcher();
  static const _inspectorActionService = GanttTaskInspectorActionService();
  static const _timelineFocusIntentService =
      GanttChartTimelineFocusIntentService();
  static const _timelineFocusIntentDispatcher =
      GanttChartTimelineFocusIntentDispatcher();
  static const _taskFocusIntentService = GanttChartTaskFocusIntentService();
  static const _taskFocusIntentDispatcher =
      GanttChartTaskFocusIntentDispatcher();
  static const _taskSelectionIntentDispatcher =
      GanttChartTaskSelectionIntentDispatcher();
  static const _taskNavigationActionService =
      GanttTaskNavigationActionService();
  static const _routeFocusIntentService = GanttChartRouteFocusIntentService();
  static const _routeFocusIntentDispatcher =
      GanttChartRouteFocusIntentDispatcher();

  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(ganttChartWorkspacePreferencesHydrationProvider.future));
    _searchController = TextEditingController(
      text: ref.read(gantt.searchQueryProvider),
    );
    _searchFocusNode = FocusNode(debugLabel: 'Gantt timeline search');
    _applyInitialRouteFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_recoverPendingScheduleOperation());
    });
  }

  @override
  void didUpdateWidget(covariant GanttChartScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialProjectId != widget.initialProjectId ||
        oldWidget.initialTaskId != widget.initialTaskId) {
      _applyInitialRouteFocus();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<gantt.GanttTask> _hostTasks = const [];
  bool _initialTaskSelectionApplied = false;
  bool _recoveryBlocked = true;
  bool _scheduleOperationPreparing = false;
  final ky.GanttScheduleOperationSession _scheduleOperationSession =
      ky.GanttScheduleOperationSession();

  @override
  Widget build(BuildContext context) {
    final projectId = ref.watch(ganttProjectFilterProvider);
    final snapshot = ref.watch(ky.ganttHostScheduleSnapshotProvider(projectId));
    return snapshot.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      ),
      error: (error, _) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 40),
                  const SizedBox(height: 12),
                  const Text('Project schedule is unavailable'),
                  const SizedBox(height: 8),
                  Text(error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () => ref.invalidate(
                      ky.ganttHostScheduleSnapshotProvider(projectId),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      data: (allTasks) => _buildWithHostTasks(context, allTasks, projectId),
    );
  }

  Widget _buildWithHostTasks(
    BuildContext context,
    List<gantt.GanttTask> allTasks,
    String? projectId,
  ) {
    _hostTasks = allTasks;
    if (!_initialTaskSelectionApplied && widget.initialTaskId != null) {
      _initialTaskSelectionApplied = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _applyInitialTaskSelection();
      });
    }
    final tasks = filterGanttTasks(
      tasks: allTasks,
      dependencyTasks: allTasks,
      query: ref.watch(gantt.searchQueryProvider),
      projectId: projectId,
      branchFocusTaskId: ref.watch(ganttBranchFocusTaskIdProvider),
      statusFilter: ref.watch(ganttTaskStatusFilterProvider),
      viewPreset: ref.watch(ganttTimelineViewProvider),
    );
    final dateRange = ref.watch(gantt.dateRangeProvider);
    final selectedTaskId = ref.watch(gantt.selectedTaskProvider);
    final viewMode = ref.watch(gantt.viewModeProvider);
    final projects = ref.watch(ky.ganttProjectSummariesProvider);
    final selectedProjectId = projectId;
    final statusFilter = ref.watch(ganttTaskStatusFilterProvider);
    final searchQuery = ref.watch(gantt.searchQueryProvider);
    final timelineView = ref.watch(ganttTimelineViewProvider);
    final branchFocusTaskId = ref.watch(ganttBranchFocusTaskIdProvider);
    final collapsedTaskIds = ref.watch(ganttCollapsedTaskIdsProvider);
    final controlsExpanded = ref.watch(ganttChartControlsExpandedProvider);
    final displayPreferences = ref.watch(ganttChartDisplayPreferencesProvider);
    final interactionPreferences = ref.watch(
      ganttChartInteractionPreferencesProvider,
    );
    final hasDurableScheduleCommandHost =
        ref.watch(ky.ganttScheduleEditorProvider) != null &&
        ref.watch(ky.ganttScheduleOperationKeySourceProvider) != null &&
        ref.watch(ky.ganttScheduleOperationJournalProvider) != null &&
        ref.watch(ky.ganttScheduleOperationReconcilerProvider) != null &&
        !_recoveryBlocked &&
        !_scheduleOperationPreparing;
    final canCreateHostTask = hasDurableScheduleCommandHost &&
        ref.watch(ky.ganttScheduleTaskIdSourceProvider) != null;
    final chartInteractionPreferences = interactionPreferences.copyWith(
      enableTaskBarDrag: hasDurableScheduleCommandHost,
      enableTaskBarResize: hasDurableScheduleCommandHost,
      showDragPreview: hasDurableScheduleCommandHost,
      showDragGuides: hasDurableScheduleCommandHost,
      showDragGuideLabels: hasDurableScheduleCommandHost,
      showDragValidationBadge: hasDurableScheduleCommandHost,
      showDropTarget: hasDurableScheduleCommandHost,
      showBlockedDropPattern: hasDurableScheduleCommandHost,
      showInteractionLift: hasDurableScheduleCommandHost,
      showInteractionGhost: hasDurableScheduleCommandHost,
      showDragHandle: hasDurableScheduleCommandHost,
      enableScheduleGuard: hasDurableScheduleCommandHost,
      showScheduleEditFeedback: hasDurableScheduleCommandHost,
    );
    ref.listen<GanttTimelineRangePreset>(ganttTimelineRangePresetProvider, (
      previous,
      next,
    ) {
      if (previous == next) return;
      _applyTimelineRangePreset(next, _hostTasks);
    });
    final selectedTask = selectedTaskId == null
        ? null
        : findGanttTaskById(flattenGanttTaskTree(allTasks), selectedTaskId);
    final taskTitlesById = {
      for (final task in flattenGanttTaskTree(allTasks)) task.id: task.title,
    };
    final presentation = _presentationService.modelFor(
      allTasks: allTasks,
      visibleTasks: tasks,
      selectedTask: selectedTask,
      selectedTaskId: selectedTaskId,
      selectedProjectId: selectedProjectId,
      branchFocusTaskId: branchFocusTaskId,
      taskTitlesById: taskTitlesById,
      projects: projects,
      searchQuery: searchQuery,
      statusFilter: statusFilter,
      timelineView: timelineView,
    );
    final taskNavigation = presentation.taskNavigation;
    final taskNavigationActions = _taskNavigationActionService.actionsFor(
      context: taskNavigation,
      onOpenTask: _openTaskInspector,
    );
    final selectionContext = presentation.selectionContext;
    final selectedTaskProjectId = selectionContext.selectedTaskProjectId;
    final hiddenSelectedTask = presentation.hiddenSelectedTask;
    const recentTaskEdits = <gantt.GanttTaskEditActivity>[];
    final emptyState = presentation.emptyState;

    return GanttChartScreenShell(
      actions: GanttChartScreenActions(
        onDismiss: _clearSelectedTask,
        onSearch: _focusTimelineSearch,
        onToggleControls: _toggleControls,
        onOpenSettings: _openViewSettings,
        onUndo: null,
        onPreviousTask: taskNavigationActions.onPreviousTask,
        onNextTask: taskNavigationActions.onNextTask,
        onClearFilters: _clearTimelineFilters,
      ),
      workspace: GanttChartScreenWorkspace(
        controlsExpanded: controlsExpanded,
        dateRange: dateRange,
        viewMode: viewMode,
        projects: projects,
        selectedProjectId: selectedProjectId,
        searchController: _searchController,
        searchFocusNode: _searchFocusNode,
        statusFilter: statusFilter,
        timelineView: timelineView,
        allTasks: allTasks,
        visibleTasks: tasks,
        searchQuery: searchQuery,
        selectedTaskId: selectedTaskId,
        collapsedTaskIds: collapsedTaskIds,
        selectionContext: selectionContext,
        displayPreferences: displayPreferences,
        interactionPreferences: chartInteractionPreferences,
        emptyState: emptyState,
        canUndoLastEdit: false,
        actions: GanttChartScreenWorkspaceActions(
          onToggleControls: _toggleControls,
          onOpenViewSettings: _openViewSettings,
          onOpenDashboard: () => ref.read(ky.ganttHostNavigationProvider).openDashboard?.(),
          onUndoLastEdit: () {},
          onClearProjectFilter: _clearProjectFilter,
          onClearBranchFocus: _clearBranchFocus,
          onClearTimelineView: _clearTimelineView,
          onClearRangePreset: _clearRangePreset,
          onClearStatusFilter: _clearStatusFilter,
          onClearSearchQuery: _clearSearchQuery,
          onClearFilters: _clearTimelineFilters,
          onTaskSelected: _openTaskInspector,
          onTaskCollapseToggled: _toggleCollapsedTask,
        ),
        taskAvatarBuilder:
            (task) => _taskAvatarService.avatarsForTask(
              task,
              selectionContext.projectsById,
            ),
        taskDateRangeValidator: hasDurableScheduleCommandHost
            ? (task, startDate, endDate) {
                if (task.revision == null || task.revision!.trim().isEmpty) {
                  return const ky.KyGanttTaskDateRangeValidation.blocked(
                    'Task revision is unavailable. Refresh the schedule.',
                  );
                }
                return _dateRangeValidationService.validate(
                  task,
                  startDate: startDate,
                  endDate: endDate,
                  tasks: allTasks,
                );
              }
            : null,
        onTaskDateRangeChanged:
            hasDurableScheduleCommandHost ? _moveTaskDateRange : null,
        onTaskDateRangeChangeRejected: (task, validation) {
          final message = validation.message;
          if (message != null && message.isNotEmpty) {
            _showScheduleCommandMessage(message);
          }
        },
      ),
      foregroundLayers: [
        GanttChartScreenTaskOverlayLayer(
          hiddenSelectedTask: hiddenSelectedTask,
          selectedTask: selectedTask,
          selectionContext: selectionContext,
          taskNavigation: taskNavigation,
          dependencyTasks: allTasks,
          recentEdits: recentTaskEdits,
          placement: interactionPreferences.inspectorPlacement,
          actions: GanttChartScreenTaskOverlayActions(
            onRevealTask: _revealSelectedTask,
            onClearSelection: _clearSelectedTask,
            inspectorActions:
                selectedTask == null
                    ? null
                    : _inspectorActionsFor(
                      selectedTask: selectedTask,
                      selectedTaskProjectId: selectedTaskProjectId,
                      onPreviousTask: taskNavigationActions.onPreviousTask,
                      onNextTask: taskNavigationActions.onNextTask,
                    ),
          ),
        ),
        if (canCreateHostTask)
          Positioned(
            right: 24,
            bottom: 24,
            child: FloatingActionButton.extended(
              key: const ValueKey('gantt-create-task-button'),
              onPressed: _createTask,
              icon: const Icon(Icons.add_rounded),
              label: const Text('New task'),
            ),
          ),
      ],
    );
  }

  Future<void> _createTask() async {
    if (!_canEditInspector || !_scheduleOperationSession.canStart) {
      _showScheduleCommandMessage('Finish or retry the pending schedule operation before creating another task.', retry: _scheduleOperationSession.canRetry);
      return;
    }
    final titleController = TextEditingController();
    try {
      final title = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Create task'),
          content: TextField(
            controller: titleController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Task title'),
            onSubmitted: (value) => Navigator.of(dialogContext).pop(value.trim()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.of(dialogContext).pop(titleController.text.trim()), child: const Text('Create')),
          ],
        ),
      );
      if (!mounted || title == null || title.trim().isEmpty) return;
      final idSource = ref.read(ky.ganttScheduleTaskIdSourceProvider);
      final keySource = ref.read(ky.ganttScheduleOperationKeySourceProvider);
      if (idSource == null || keySource == null) {
        _showScheduleCommandMessage('The host must configure task ID and operation-key sources before creating tasks.');
        return;
      }
      final range = ref.read(gantt.dateRangeProvider);
      final projectId = ref.read(ganttProjectFilterProvider);
      final task = gantt.GanttTask(
        id: idSource.nextTaskId(),
        title: title.trim(),
        startDate: range.start,
        endDate: range.end,
        projectId: projectId,
      );
      final operation = _scheduleCommandFactory.createTask(
        task: task,
        schedule: flattenGanttTaskTree(_hostTasks),
        idempotencyKey: keySource.nextKey(),
        projectId: projectId,
      );
      await _submitScheduleOperation(operation);
    } catch (error) {
      if (mounted) _showScheduleCommandMessage('Task creation could not be confirmed: $error');
    } finally {
      titleController.dispose();
    }
  }

  Future<void> _deleteTask(gantt.GanttTask task) async {
    if (!_canEditInspector || !_scheduleOperationSession.canStart) {
      _showScheduleCommandMessage('Finish or retry the pending schedule operation before deleting a task.', retry: _scheduleOperationSession.canRetry);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('Delete “${task.title}”? This change will be submitted to the project host.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel')),
          FilledButton.tonal(onPressed: () => Navigator.of(dialogContext).pop(true), child: const Text('Delete')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      final keySource = ref.read(ky.ganttScheduleOperationKeySourceProvider);
      if (keySource == null) throw StateError('Host operation-key source is unavailable.');
      final projectId = task.projectId ?? ref.read(ganttProjectFilterProvider);
      final operation = _scheduleCommandFactory.deleteTask(
        task: task,
        idempotencyKey: keySource.nextKey(),
        projectId: projectId,
      );
      final deleted = await _submitScheduleOperation(operation);
      if (deleted) _clearSelectedTask();
    } catch (error) {
      if (mounted) _showScheduleCommandMessage('Task deletion could not be confirmed: $error');
    }
  }

  void _moveTaskDateRange(
    gantt.GanttTask task,
    DateTime startDate,
    DateTime endDate,
  ) {
    if (!_scheduleOperationSession.canStart) {
      _showScheduleCommandMessage(
        'A schedule update is awaiting confirmation. Retry it before making another change.',
        retry: _scheduleOperationSession.canRetry,
      );
      return;
    }

    try {
      final keySource = ref.read(ky.ganttScheduleOperationKeySourceProvider);
      if (keySource == null) {
        _showScheduleCommandMessage(
          'Schedule editing is unavailable because the host has not configured operation keys.',
        );
        return;
      }
      final operation = _scheduleCommandFactory.updateTaskDateRange(
        task: task,
        startDate: startDate,
        endDate: endDate,
        idempotencyKey: keySource.nextKey(),
        projectId: task.projectId ?? ref.read(ganttProjectFilterProvider),
      );
      unawaited(_submitScheduleOperation(operation));
    } catch (error) {
      _showScheduleCommandMessage('Schedule update was not submitted: $error');
    }
  }

  ky.GanttScheduleOperationRecoveryCoordinator get _operationRecoveryCoordinator =>
      ky.GanttScheduleOperationRecoveryCoordinator(
        journal: ref.read(ky.ganttScheduleOperationJournalProvider),
        reconciler: ref.read(ky.ganttScheduleOperationReconcilerProvider),
        session: _scheduleOperationSession,
        dispatcher: ref.read(ky.ganttScheduleCommandDispatcherProvider),
      );

  Future<void> _recoverPendingScheduleOperation() async {
    ky.GanttScheduleRecoveryOutcome result;
    try {
      result = await _operationRecoveryCoordinator.recover();
    } catch (error) {
      if (!mounted) return;
      setState(() => _recoveryBlocked = true);
      _showRecoveryCheckMessage('Could not reconcile the previous schedule operation: $error');
      return;
    }
    if (!mounted) return;
    setState(() {
      _recoveryBlocked = result == ky.GanttScheduleRecoveryOutcome.inProgress ||
          result == ky.GanttScheduleRecoveryOutcome.unknown ||
          result == ky.GanttScheduleRecoveryOutcome.unavailable;
    });
    switch (result) {
      case ky.GanttScheduleRecoveryOutcome.noPendingOperation:
      case ky.GanttScheduleRecoveryOutcome.alreadyCommitted:
        if (result == ky.GanttScheduleRecoveryOutcome.alreadyCommitted) {
          _showScheduleCommandMessage('A previous schedule operation was confirmed by the host.');
        }
        break;
      case ky.GanttScheduleRecoveryOutcome.replayed:
        _showScheduleCommandMessage('A pending schedule operation was safely replayed.');
        break;
      case ky.GanttScheduleRecoveryOutcome.revisionConflict:
        _showScheduleCommandMessage('A previous schedule operation conflicted with a newer revision. Review the refreshed schedule.');
        break;
      case ky.GanttScheduleRecoveryOutcome.inProgress:
        _showRecoveryCheckMessage('A previous schedule operation is still being processed by the host.');
        break;
      case ky.GanttScheduleRecoveryOutcome.unknown:
        _showRecoveryCheckMessage('The outcome of a previous schedule operation is unknown. It remains journaled; reconcile again before editing.');
        break;
      case ky.GanttScheduleRecoveryOutcome.unavailable:
        _showRecoveryCheckMessage('Crash-safe schedule editing is unavailable until the host configures its operation journal and reconciler.');
        break;
    }
  }

  void _showRecoveryCheckMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(message),
        action: SnackBarAction(
          label: 'Check again',
          onPressed: () => unawaited(_recoverPendingScheduleOperation()),
        ),
      ));
  }

  Future<bool> _submitScheduleOperation(
    ky.GanttScheduleCommandOperation operation,
  ) async {
    if (_scheduleOperationPreparing) return false;
    setState(() => _scheduleOperationPreparing = true);
    try {
      final outcome = await _operationRecoveryCoordinator.submit(operation);
      if (!mounted) return false;
      _showScheduleOperationOutcome(outcome);
      return outcome == ky.GanttScheduleOperationOutcome.succeeded;
    } catch (error) {
      if (mounted) {
        setState(() => _recoveryBlocked = true);
        _showRecoveryCheckMessage('The schedule operation could not be finalized safely: $error. Reconcile the host journal before editing again.');
      }
      return false;
    } finally {
      if (mounted) setState(() => _scheduleOperationPreparing = false);
    }
  }

  Future<void> _retryPendingScheduleOperation() async {
    try {
      final outcome = await _operationRecoveryCoordinator.retry();
      if (!mounted) return;
      setState(() {});
      _showScheduleOperationOutcome(outcome);
    } catch (error) {
      if (!mounted) return;
      setState(() => _recoveryBlocked = true);
      _showRecoveryCheckMessage('The operation outcome could not be finalized: $error. Reconcile the host journal before editing again.');
    }
  }

  void _showScheduleOperationOutcome(
    ky.GanttScheduleOperationOutcome outcome,
  ) {
    switch (outcome) {
      case ky.GanttScheduleOperationOutcome.succeeded:
        _showScheduleCommandMessage('Schedule updated.');
        break;
      case ky.GanttScheduleOperationOutcome.revisionConflict:
        _showScheduleCommandMessage(
          'The schedule changed elsewhere. The latest snapshot is being refreshed; review it before editing again.',
        );
        break;
      case ky.GanttScheduleOperationOutcome.retryableFailure:
        _showScheduleCommandMessage(
          'Schedule update could not be confirmed: ${_scheduleOperationSession.lastError}',
          retry: true,
        );
        break;
      case ky.GanttScheduleOperationOutcome.busy:
        _showScheduleCommandMessage(
          'Another schedule operation is already awaiting confirmation.',
          retry: _scheduleOperationSession.canRetry,
        );
        break;
    }
  }
  void _showScheduleCommandMessage(String message, {bool retry = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: retry
              ? SnackBarAction(
                  label: 'Retry',
                  onPressed: () => unawaited(_retryPendingScheduleOperation()),
                )
              : null,
        ),
      );
  }

  void _openTaskInspector(String taskId) {
    ref.read(gantt.selectedTaskProvider.notifier).state = taskId;
  }

  void _clearSelectedTask() {
    ref.read(gantt.selectedTaskProvider.notifier).state = null;
  }

  void _clearProjectFilter() {
    _applyTimelineFocusIntent(
      _timelineFocusIntentService.clearProject(_timelineFocusSnapshot()),
    );
  }

  void _clearBranchFocus() {
    _applyTimelineFocusIntent(
      _timelineFocusIntentService.clearBranch(_timelineFocusSnapshot()),
    );
  }

  void _clearTimelineView() {
    _applyTimelineFocusIntent(
      _timelineFocusIntentService.clearView(_timelineFocusSnapshot()),
    );
  }

  void _clearRangePreset() {
    _applyTimelineFocusIntent(
      _timelineFocusIntentService.clearRange(_timelineFocusSnapshot()),
    );
  }

  void _clearStatusFilter() {
    _applyTimelineFocusIntent(
      _timelineFocusIntentService.clearStatus(_timelineFocusSnapshot()),
    );
  }

  void _clearSearchQuery() {
    _applyTimelineFocusIntent(
      _timelineFocusIntentService.clearQuery(_timelineFocusSnapshot()),
    );
  }

  void _clearTimelineFilters() {
    _applyTimelineFocusIntent(
      _timelineFocusIntentService.clearAll(_timelineFocusSnapshot()),
    );
  }

  GanttChartTimelineFocusSnapshot _timelineFocusSnapshot() {
    return GanttChartTimelineFocusSnapshot(
      query: ref.read(gantt.searchQueryProvider),
      projectId: ref.read(ganttProjectFilterProvider),
      branchFocusTaskId: ref.read(ganttBranchFocusTaskIdProvider),
      viewPreset: ref.read(ganttTimelineViewProvider),
      rangePreset: ref.read(ganttTimelineRangePresetProvider),
      statusFilter: ref.read(ganttTaskStatusFilterProvider),
    );
  }

  void _applyTimelineFocusIntent(GanttChartTimelineFocusIntentResult result) {
    _timelineFocusIntentDispatcher.dispatch(
      intent: result,
      onClearSearchController: _searchController.clear,
      onApplyFocus: _applyTimelineFocusSnapshot,
      onApplyRangePreset:
          (preset) => _applyTimelineRangePreset(
            preset,
            _hostTasks,
          ),
    );
  }

  void _applyTimelineFocusSnapshot(GanttChartTimelineFocusSnapshot focus) {
    ref.read(gantt.searchQueryProvider.notifier).state = focus.query;
    ref.read(ganttProjectFilterProvider.notifier).state = focus.projectId;
    ref.read(ganttBranchFocusTaskIdProvider.notifier).state =
        focus.branchFocusTaskId;
    ref.read(ganttTimelineViewProvider.notifier).state = focus.viewPreset;
    ref.read(ganttTaskStatusFilterProvider.notifier).state = focus.statusFilter;
    ref
        .read(ganttChartWorkspacePreferencesProvider.notifier)
        .setTimelineRangePreset(focus.rangePreset);
  }

  void _toggleCollapsedTask(String taskId) {
    _taskFocusIntentDispatcher.dispatchCollapsedTaskIds(
      collapsedTaskIds: _taskFocusIntentService.toggleCollapsedTask(
        collapsedTaskIds: ref.read(ganttCollapsedTaskIdsProvider),
        taskId: taskId,
      ),
      onApplyCollapsedTaskIds: _applyCollapsedTaskIds,
    );
  }

  void _focusTaskBranch(String taskId) {
    _taskFocusIntentDispatcher.dispatchBranchFocus(
      intent: _taskFocusIntentService.focusBranch(
        taskId: taskId,
        collapsedTaskIds: ref.read(ganttCollapsedTaskIdsProvider),
      ),
      onApplyBranchFocus: _applyBranchFocus,
      onApplyCollapsedTaskIds: _applyCollapsedTaskIds,
    );
  }

  void _applyBranchFocus(String taskId) {
    ref.read(ganttBranchFocusTaskIdProvider.notifier).state = taskId;
  }

  void _applyCollapsedTaskIds(Set<String> collapsedTaskIds) {
    ref.read(ganttCollapsedTaskIdsProvider.notifier).state = collapsedTaskIds;
  }

  void _revealSelectedTask() {
    _applyTaskSelectionIntent(
      _taskFocusIntentService.revealSelectedTask(
        ref.read(gantt.selectedTaskProvider),
      ),
    );
  }

  bool get _canEditInspector =>
      ref.read(ky.ganttScheduleEditorProvider) != null &&
      ref.read(ky.ganttScheduleOperationKeySourceProvider) != null &&
      ref.read(ky.ganttScheduleOperationJournalProvider) != null &&
      ref.read(ky.ganttScheduleOperationReconcilerProvider) != null &&
      !_recoveryBlocked &&
      !_scheduleOperationPreparing;

  void _submitInspectorUpdate(gantt.GanttTask currentTask, gantt.GanttTask proposedTask) {
    if (!_canEditInspector) {
      _showScheduleCommandMessage('Inspector editing is unavailable because the host has not configured durable schedule commands.');
      return;
    }
    if (!_scheduleOperationSession.canStart) {
      _showScheduleCommandMessage(
        'A schedule update is awaiting confirmation. Retry it before making another change.',
        retry: _scheduleOperationSession.canRetry,
      );
      return;
    }
    try {
      final keySource = ref.read(ky.ganttScheduleOperationKeySourceProvider);
      if (keySource == null) {
        _showScheduleCommandMessage(
          'Schedule editing is unavailable because the host has not configured operation keys.',
        );
        return;
      }
      final operation = _scheduleCommandFactory.updateTask(
        currentTask: currentTask,
        proposedTask: proposedTask,
        schedule: flattenGanttTaskTree(_hostTasks),
        idempotencyKey: keySource.nextKey(),
        projectId: currentTask.projectId ?? ref.read(ganttProjectFilterProvider),
      );
      unawaited(_submitScheduleOperation(operation));
    } catch (error) {
      _showScheduleCommandMessage('Inspector update was not submitted: $error');
    }
  }

  GanttTaskInspectorActions _inspectorActionsFor({
    required gantt.GanttTask selectedTask,
    required String? selectedTaskProjectId,
    required VoidCallback? onPreviousTask,
    required VoidCallback? onNextTask,
  }) {
    return _inspectorActionService.actionsFor(
      onClearSelection: _clearSelectedTask,
      onPreviousTask: onPreviousTask,
      onNextTask: onNextTask,
      onFocusBranch: () => _focusTaskBranch(selectedTask.id),
      onDeleteTask: _canEditInspector ? () => _deleteTask(selectedTask) : null,
      onTaskSelected: _openTaskInspector,
      onOpenProject:
          selectedTaskProjectId == null
              ? null
              : () => ref.read(ky.ganttHostNavigationProvider).openProject?.(selectedTaskProjectId),
      onTaskKindChanged: _canEditInspector
          ? (kind) => _submitInspectorUpdate(
                selectedTask,
                selectedTask.copyWith(kind: kind),
              )
          : null,
      onStartDateChanged: _canEditInspector
          ? (date) => _submitInspectorUpdate(
                selectedTask,
                selectedTask.copyWith(startDate: date),
              )
          : null,
      onEndDateChanged: _canEditInspector
          ? (date) => _submitInspectorUpdate(
                selectedTask,
                selectedTask.copyWith(endDate: date),
              )
          : null,
      onMilestoneDateChanged: _canEditInspector
          ? (date) => _submitInspectorUpdate(
                selectedTask,
                selectedTask.copyWith(
                  startDate: date,
                  endDate: date,
                  kind: gantt.GanttTaskKind.milestone,
                ),
              )
          : null,
      onDependencyChanged: _canEditInspector
          ? (dependencyId) {
              _submitInspectorUpdate(
                selectedTask,
                dependencyId == null
                    ? selectedTask.copyWith(clearDependency: true)
                    : selectedTask.copyWith(dependsOn: dependencyId),
              );
            }
          : null,
      onProgressChanged: _canEditInspector
          ? (progress) => _submitInspectorUpdate(
                selectedTask,
                selectedTask.copyWith(progress: progress),
              )
          : null,
    );
  }

  void _toggleControls() {
    _setControlsExpanded(
      _controlIntentService.nextControlsExpanded(
        controlsExpanded: ref.read(ganttChartControlsExpandedProvider),
      ),
    );
  }

  void _openViewSettings() {
    showDialog<void>(
      context: context,
      builder: (context) => const GanttChartViewSettingsDialog(),
    );
  }

  void _focusTimelineSearch() {
    _controlIntentDispatcher.dispatchSearchFocus(
      intent: _controlIntentService.focusSearch(
        controlsExpanded: ref.read(ganttChartControlsExpandedProvider),
      ),
      onExpandControls: () => _setControlsExpanded(true),
      onScheduleSearchFocus: _scheduleTimelineSearchFocus,
    );
  }

  void _scheduleTimelineSearchFocus({required bool selectText}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      _searchFocusNode.requestFocus();
      if (selectText) {
        _searchController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _searchController.text.length,
        );
      }
    });
  }

  void _setControlsExpanded(bool controlsExpanded) {
    ref
        .read(ganttChartWorkspacePreferencesProvider.notifier)
        .setControlsExpanded(controlsExpanded);
  }

  void _applyTimelineRangePreset(
    GanttTimelineRangePreset preset,
    List<gantt.GanttTask> tasks,
  ) {
    final range = _timelineFocusIntentService.rangeForPreset(
      preset: preset,
      tasks: tasks,
    );
    ref.read(gantt.dateRangeProvider.notifier).state = range;
  }

  void _applyInitialRouteFocus() {
    Future<void>(() {
      if (!mounted) return;

      final result = _routeFocusIntentService.projectFocusFor(
        projectId: widget.initialProjectId,
        availableProjectIds: ref
            .read(ky.ganttProjectSummariesProvider)
            .map((project) => project.id),
      );
      _routeFocusIntentDispatcher.dispatchProjectFocus(
        intent: result,
        onApplyProjectFocus: _applyInitialProjectFocus,
        onResolveTaskSelection: _applyInitialTaskSelection,
      );
    });
  }

  void _applyInitialProjectFocus(String projectId) {
    ref.read(ganttProjectFilterProvider.notifier).state = projectId;
  }

  void _applyInitialTaskSelection() {
    final result = _routeFocusIntentService.taskSelectionFor(
      taskId: widget.initialTaskId,
      visibleTasks: filterGanttTasks(
        tasks: _hostTasks,
        dependencyTasks: _hostTasks,
        query: ref.read(gantt.searchQueryProvider),
        projectId: ref.read(ganttProjectFilterProvider),
        branchFocusTaskId: ref.read(ganttBranchFocusTaskIdProvider),
        statusFilter: ref.read(ganttTaskStatusFilterProvider),
        viewPreset: ref.read(ganttTimelineViewProvider),
      ),
    );
    _routeFocusIntentDispatcher.dispatchTaskSelection(
      intent: result,
      onSelectTask: _openTaskInspector,
    );
  }

  void _applyTaskSelectionIntent(GanttChartTaskSelectionIntentResult intent) {
    _taskSelectionIntentDispatcher.dispatch(
      intent: intent,
      onClearTimelineFocus: _clearTimelineFilters,
      onSelectTask: _openTaskInspector,
    );
  }
}
