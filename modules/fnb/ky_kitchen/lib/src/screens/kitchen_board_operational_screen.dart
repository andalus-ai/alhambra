import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/kitchen_board_async_coordinator.dart';
import '../controllers/kitchen_board_controller.dart';
import '../models/kitchen_ticket_action.dart';
import '../widgets/kitchen_ticket_audit_history_panel.dart';
import 'kitchen_board_screen.dart';

/// Operational Kitchen Board wired to durable reads and operator commands.
///
/// The host must construct [coordinator] with authenticated trusted scope,
/// authorization-aware ports and a command factory bound to the current
/// authenticated operator. This widget never derives identity or scope.
class KitchenBoardOperationalScreen extends StatefulWidget {
  const KitchenBoardOperationalScreen({
    super.key,
    required this.controller,
    required this.coordinator,
    this.padding = const EdgeInsets.all(12),
    this.wideBreakpoint = 920,
    this.maxContentWidth = 1280,
    this.showDurableHistory = true,
    this.onRefreshError,
  });

  final KitchenBoardController controller;
  final KitchenBoardAsyncCoordinator coordinator;
  final EdgeInsetsGeometry padding;
  final double wideBreakpoint;
  final double maxContentWidth;
  final bool showDurableHistory;
  final ValueChanged<Object>? onRefreshError;

  @override
  State<KitchenBoardOperationalScreen> createState() =>
      _KitchenBoardOperationalScreenState();
}

class _KitchenBoardOperationalScreenState
    extends State<KitchenBoardOperationalScreen> {
  String? _observedStationId;
  String? _observedTicketId;

  @override
  void initState() {
    super.initState();
    _observedStationId = widget.controller.selectedStationId;
    _observedTicketId = widget.controller.selectedTicketId;
    widget.controller.addListener(_onControllerChanged);
    widget.coordinator.addListener(_onCoordinatorChanged);
    assert(identical(widget.coordinator.controller, widget.controller));
    unawaited(_loadBoard());
    _refreshSelectedHistory();
  }

  @override
  void didUpdateWidget(covariant KitchenBoardOperationalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _observedStationId = widget.controller.selectedStationId;
      _observedTicketId = widget.controller.selectedTicketId;
    }
    assert(identical(widget.coordinator.controller, widget.controller));
    if (oldWidget.coordinator != widget.coordinator) {
      oldWidget.coordinator.removeListener(_onCoordinatorChanged);
      widget.coordinator.addListener(_onCoordinatorChanged);
      unawaited(_loadBoard());
      _refreshSelectedHistory();
    }
  }

  void _onControllerChanged() {
    final stationId = widget.controller.selectedStationId;
    final ticketId = widget.controller.selectedTicketId;
    if (stationId != _observedStationId) {
      _observedStationId = stationId;
      unawaited(_loadBoard());
    }
    if (ticketId != _observedTicketId) {
      _observedTicketId = ticketId;
      if (ticketId == null) {
        widget.coordinator.clearActionHistoryView();
      } else {
        unawaited(_loadHistory(ticketId));
      }
    }
  }

  void _onCoordinatorChanged() {
    if (mounted) setState(() {});
  }

  void _refreshSelectedHistory() {
    final ticketId = widget.controller.selectedTicketId;
    if (ticketId != null) {
      unawaited(_loadHistory(ticketId));
    }
  }

  Future<void> _loadBoard() async {
    await widget.coordinator.refresh();
  }

  Future<void> _loadHistory(String ticketId) async {
    await widget.coordinator.refreshActionHistory(ticketId: ticketId);
  }

  Future<void> _applyAction(KitchenTicketAction action) async {
    final ticketId = widget.controller.selectedTicketId;
    if (ticketId == null) return;
    try {
      final result = await widget.coordinator.applyAction(
        ticketId: ticketId,
        action: action,
      );
      if (!mounted) return;
      if (result != null) _refreshSelectedHistory();
    } catch (error) {
      if (!mounted) return;
      widget.onRefreshError?.call(error);
    }
  }

  Future<void> _refresh() async {
    final loaded = await widget.coordinator.refresh();
    if (!mounted) return;
    final error = widget.coordinator.error;
    if (!loaded && error != null) widget.onRefreshError?.call(error);
    _refreshSelectedHistory();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    widget.coordinator.removeListener(_onCoordinatorChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final coordinator = widget.coordinator;
    final selectedTicketId = widget.controller.selectedTicketId;
    return Column(
      children: [
        Padding(
          padding: widget.padding,
          child: Row(
            children: [
              Expanded(child: _statusLabel(context, coordinator)),
              IconButton(
                tooltip: 'Refresh kitchen board',
                onPressed: coordinator.status == KitchenBoardLoadStatus.loading ||
                        coordinator.status == KitchenBoardLoadStatus.refreshing
                    ? null
                    : _refresh,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
        ),
        if (coordinator.status == KitchenBoardLoadStatus.loading ||
            coordinator.status == KitchenBoardLoadStatus.refreshing ||
            coordinator.actionInProgress)
          const LinearProgressIndicator(),
        if (coordinator.status == KitchenBoardLoadStatus.error)
          MaterialBanner(
            content: Text('Kitchen board could not be synchronized: ${coordinator.error}'),
            actions: [
              TextButton(onPressed: _refresh, child: const Text('Retry')),
            ],
          ),
        if (coordinator.lastTransitionFeedback case final feedback?)
          MaterialBanner(
            content: Text(feedback.message),
            actions: [
              TextButton(
                onPressed: coordinator.clearLastTransitionFeedback,
                child: const Text('Dismiss'),
              ),
            ],
          ),
        Expanded(
          child: KitchenBoardScreen(
            controller: widget.controller,
            wideBreakpoint: widget.wideBreakpoint,
            maxContentWidth: widget.maxContentWidth,
            onTicketActionSelected: (action) => _applyAction(action),
          ),
        ),
        if (widget.showDurableHistory && selectedTicketId != null)
          ExpansionTile(
            title: const Text('Persisted ticket activity'),
            initiallyExpanded: false,
            children: [
              Padding(
                padding: widget.padding,
                child: KitchenTicketAuditHistoryPanel(
                  ticketId: selectedTicketId,
                  records: coordinator.actionAuditHistory,
                  loading: coordinator.historyLoading,
                  error: coordinator.historyError,
                  onRefresh: () => _refreshSelectedHistory(),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _statusLabel(
    BuildContext context,
    KitchenBoardAsyncCoordinator coordinator,
  ) {
    final theme = Theme.of(context);
    final status = switch (coordinator.status) {
      KitchenBoardLoadStatus.idle => 'Not loaded',
      KitchenBoardLoadStatus.loading => 'Loading kitchen tickets',
      KitchenBoardLoadStatus.refreshing => 'Synchronizing kitchen tickets',
      KitchenBoardLoadStatus.loaded => 'Kitchen board synchronized',
      KitchenBoardLoadStatus.error => 'Kitchen board is offline',
    };
    return Text(
      coordinator.actionInProgress ? 'Saving operator action…' : status,
      style: theme.textTheme.labelMedium,
    );
  }
}
