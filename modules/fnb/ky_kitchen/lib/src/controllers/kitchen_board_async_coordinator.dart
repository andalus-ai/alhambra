import 'package:flutter/foundation.dart';

import 'kitchen_board_controller.dart';
import '../models/kitchen_ticket.dart';
import '../models/kitchen_ticket_action.dart';
import '../models/kitchen_ticket_query.dart';
import '../models/kitchen_ticket_queue.dart';
import '../models/kitchen_ticket_transition.dart';

/// Lifecycle of a durable kitchen board read.
enum KitchenBoardLoadStatus { idle, loading, refreshing, loaded, error }

enum KitchenTicketActionLifecycle {
  submitting,
  reconciling,
  reconciliationRequired,
}

class _KitchenTicketActionOperation {
  const _KitchenTicketActionOperation({
    required this.lifecycle,
    required this.stationId,
  });
  final KitchenTicketActionLifecycle lifecycle;
  final String? stationId;
}

/// Coordinates durable ticket reads and transitions with the legacy board.
///
/// This class deliberately does not own authentication, authorization,
/// persistence, routing, subscriptions or command identity generation.
/// [trustedScopeId] must be resolved by the host, and [commandFactory] must
/// create a fresh idempotency key and trusted operator context for each intent.
class KitchenBoardAsyncCoordinator extends ChangeNotifier {
  KitchenBoardAsyncCoordinator({
    required this.controller,
    required KitchenTicketQueryPort queryPort,
    required KitchenTicketTransitionPort transitionPort,
    required this.trustedScopeId,
    required KitchenTicketTransitionCommand Function(
      KitchenTicket ticket,
      KitchenTicketAction action,
    )
    commandFactory,
  }) : _queryPort = queryPort,
       _transitionPort = transitionPort,
       _commandFactory = commandFactory;

  final KitchenBoardController controller;
  final KitchenTicketQueryPort _queryPort;
  final KitchenTicketTransitionPort _transitionPort;
  final String trustedScopeId;
  final KitchenTicketTransitionCommand Function(
    KitchenTicket ticket,
    KitchenTicketAction action,
  )
  _commandFactory;

  KitchenBoardLoadStatus _status = KitchenBoardLoadStatus.idle;
  Object? _error;
  KitchenTicketTransitionResult? _lastTransitionResult;
  KitchenTicketTransitionFeedback? _lastTransitionFeedback;
  final Set<String> _actionTicketIdsInProgress = {};
  final Map<String, _KitchenTicketActionOperation> _actionOperations = {};
  bool _historyLoading = false;
  Object? _historyError;
  List<KitchenTicketActionAuditRecord> _actionAuditHistory = const [];
  int _historyRequestGeneration = 0;
  String? _lastActionBlockReason;
  bool _disposed = false;
  int _requestGeneration = 0;

  KitchenBoardLoadStatus get status => _status;
  Object? get error => _error;
  KitchenTicketTransitionResult? get lastTransitionResult =>
      _lastTransitionResult;
  KitchenTicketTransitionFeedback? get lastTransitionFeedback =>
      _lastTransitionFeedback;

  /// Clears only the operator-facing feedback; it does not change ticket state.
  void clearLastTransitionFeedback() {
    _lastTransitionFeedback = null;
    if (!_disposed) notifyListeners();
  }

  /// Whether at least one durable ticket action is currently in flight.
  bool get actionInProgress => _actionTicketIdsInProgress.isNotEmpty;

  /// Whether [ticketId] already has a durable action in flight.
  bool isActionInProgress(String ticketId) =>
      _actionTicketIdsInProgress.contains(ticketId);

  KitchenTicketActionLifecycle? actionLifecycleFor(String ticketId) =>
      _actionOperations[ticketId]?.lifecycle;

  Set<String> get ticketsRequiringReconciliation => Set.unmodifiable(
    _actionOperations.entries
        .where(
          (entry) =>
              entry.value.lifecycle ==
              KitchenTicketActionLifecycle.reconciliationRequired,
        )
        .map((entry) => entry.key),
  );

  bool get historyLoading => _historyLoading;
  Object? get historyError => _historyError;
  List<KitchenTicketActionAuditRecord> get actionAuditHistory =>
      List<KitchenTicketActionAuditRecord>.unmodifiable(_actionAuditHistory);
  String? get lastActionBlockReason => _lastActionBlockReason;
  bool get hasData => _status == KitchenBoardLoadStatus.loaded ||
      controller.queue.tickets.isNotEmpty;

  /// Loads the current station scope, discarding responses made obsolete by
  /// a later refresh or by a station selection change.
  Future<bool> refresh() async {
    if (_disposed) return false;
    final generation = ++_requestGeneration;
    final requestedStationId = controller.selectedStationId;
    _setState(
      status: controller.queue.tickets.isEmpty
          ? KitchenBoardLoadStatus.loading
          : KitchenBoardLoadStatus.refreshing,
      error: null,
    );

    try {
      final tickets = await _queryPort.listTickets(
        trustedScopeId: trustedScopeId,
        stationId: requestedStationId,
      );
      if (_disposed ||
          generation != _requestGeneration ||
          requestedStationId != controller.selectedStationId) {
        return false;
      }
      controller.updateData(
        queue: KitchenTicketQueue(
          tickets: tickets,
          now: controller.queue.now,
        ),
      );
      for (final entry in _actionOperations.entries.toList()) {
        if (entry.value.stationId == requestedStationId &&
            entry.value.lifecycle ==
                KitchenTicketActionLifecycle.reconciliationRequired) {
          _actionOperations.remove(entry.key);
        }
      }
      _setState(status: KitchenBoardLoadStatus.loaded, error: null);
      return true;
    } catch (error) {
      if (_disposed ||
          generation != _requestGeneration ||
          requestedStationId != controller.selectedStationId) {
        return false;
      }
      _setState(status: KitchenBoardLoadStatus.error, error: error);
      return false;
    }
  }

  /// Sends an operator action through the durable transition port.
  ///
  /// The command factory must use the ticket's current [stateVersion] and
  /// stage. The durable adapter remains authoritative and may reject stale
  /// commands. The board is refreshed after every returned outcome so the
  /// UI reconciles with persisted state, including duplicate/stale outcomes.
  Future<KitchenTicketTransitionResult?> applyAction({
    required String ticketId,
    required KitchenTicketAction action,
  }) async {
    if (_disposed || _actionTicketIdsInProgress.contains(ticketId)) {
      return null;
    }
    if (_actionOperations[ticketId]?.lifecycle ==
        KitchenTicketActionLifecycle.reconciliationRequired) {
      _lastActionBlockReason =
          'Refresh the ticket from the authoritative board before taking another action.';
      notifyListeners();
      return null;
    }
    final ticket = _findTicket(ticketId);
    if (ticket == null) return null;

    final blockReason = controller.ticketActionBlockReason(
      ticket: ticket,
      action: action,
    );
    if (blockReason != null) {
      _lastActionBlockReason = blockReason;
      notifyListeners();
      return null;
    }

    final command = _commandFactory(ticket, action);
    if (command.ticketId != ticket.id ||
        command.expectedStage != ticket.stage ||
        command.expectedStateVersion != ticket.stateVersion) {
      throw ArgumentError(
        'commandFactory must preserve ticket identity, stage and stateVersion',
      );
    }

    final actionStationId = controller.selectedStationId;
    _actionTicketIdsInProgress.add(ticketId);
    _actionOperations[ticketId] = _KitchenTicketActionOperation(
      lifecycle: KitchenTicketActionLifecycle.submitting,
      stationId: actionStationId,
    );
    _lastActionBlockReason = null;
    _lastTransitionResult = null;
    _lastTransitionFeedback = null;
    _setState(status: _status, error: null);
    try {
      final result = await _transitionPort.transitionTicket(
        trustedScopeId: trustedScopeId,
        command: command,
      );
      if (_disposed) return result;
      _lastTransitionResult = result;
      _lastTransitionFeedback = _feedbackFor(result.outcome);
      _actionOperations[ticketId] = _KitchenTicketActionOperation(
        lifecycle: KitchenTicketActionLifecycle.reconciling,
        stationId: actionStationId,
      );
      // Reconcile stale state from the authoritative query. Never replay the
      // old command; a later operator attempt must be a new intent.
      final refreshed = await refresh();
      final reconciled =
          refreshed && controller.selectedStationId == actionStationId;
      if (!reconciled) {
        _actionOperations[ticketId] = _KitchenTicketActionOperation(
          lifecycle: KitchenTicketActionLifecycle.reconciliationRequired,
          stationId: actionStationId,
        );
      }
      if (!reconciled &&
          result.outcome == KitchenTicketTransitionOutcome.applied) {
        _lastTransitionFeedback = const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.reconciliationFailed,
          message:
              'The action was accepted, but the latest ticket state could not be loaded. Refresh before taking another action.',
        );
      }
      return result;
    } catch (error) {
      if (!_disposed) {
        _actionOperations[ticketId] = _KitchenTicketActionOperation(
          lifecycle: KitchenTicketActionLifecycle.reconciliationRequired,
          stationId: actionStationId,
        );
        _lastTransitionFeedback = const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.uncertain,
          message:
              'The action outcome could not be confirmed. Refresh the ticket before trying again; do not repeat the previous command.',
        );
        _setState(status: KitchenBoardLoadStatus.error, error: error);
      }
      rethrow;
    } finally {
      if (!_disposed) {
        _actionTicketIdsInProgress.remove(ticketId);
        if (_actionOperations[ticketId]?.lifecycle ==
            KitchenTicketActionLifecycle.reconciling) {
          _actionOperations.remove(ticketId);
        }
        notifyListeners();
      }
    }
  }

  /// Loads durable operator history for the currently selected ticket.
  ///
  /// Responses for a ticket that is no longer selected are discarded so a
  /// slower request cannot replace the newly selected ticket's history.
  Future<bool> refreshActionHistory({required String ticketId}) async {
    if (_disposed) return false;
    final generation = ++_historyRequestGeneration;
    _historyLoading = true;
    _historyError = null;
    notifyListeners();
    try {
      final records = await _transitionPort.listTicketActionHistory(
        trustedScopeId: trustedScopeId,
        ticketId: ticketId,
      );
      if (_disposed ||
          generation != _historyRequestGeneration ||
          controller.selectedTicketId != ticketId) {
        return false;
      }
      _actionAuditHistory = List<KitchenTicketActionAuditRecord>.unmodifiable(
        records,
      );
      return true;
    } catch (error) {
      if (!_disposed && generation == _historyRequestGeneration) {
        _historyError = error;
      }
      return false;
    } finally {
      if (!_disposed && generation == _historyRequestGeneration) {
        _historyLoading = false;
        notifyListeners();
      }
    }
  }

  /// Invalidates any in-flight history read and clears its presentation state.
  void clearActionHistoryView() {
    _historyRequestGeneration++;
    _historyLoading = false;
    _historyError = null;
    _actionAuditHistory = const [];
    if (!_disposed) notifyListeners();
  }

  KitchenTicketTransitionFeedback _feedbackFor(
    KitchenTicketTransitionOutcome outcome,
  ) {
    return switch (outcome) {
      KitchenTicketTransitionOutcome.applied =>
        const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.applied,
          message: 'Ticket action saved.',
        ),
      KitchenTicketTransitionOutcome.duplicate =>
        const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.duplicate,
          message: 'This action was already applied. The ticket has been refreshed.',
        ),
      KitchenTicketTransitionOutcome.idempotencyConflict =>
        const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.conflict,
          message:
              'The command ID was already used for a different action. No retry was sent; review the refreshed ticket.',
        ),
      KitchenTicketTransitionOutcome.ticketNotFound =>
        const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.missing,
          message: 'This ticket no longer exists in the current scope.',
        ),
      KitchenTicketTransitionOutcome.staleState =>
        const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.stale,
          message:
              'The ticket changed before this action was saved. The latest state has been requested; review it before acting again.',
        ),
      KitchenTicketTransitionOutcome.unavailable =>
        const KitchenTicketTransitionFeedback(
          kind: KitchenTicketTransitionFeedbackKind.unavailable,
          message:
              'The service could not confirm whether this action was saved. Refresh the ticket before trying again.',
        ),
    };
  }

  KitchenTicket? _findTicket(String ticketId) {
    for (final ticket in controller.queue.tickets) {
      if (ticket.id == ticketId) return ticket;
    }
    return null;
  }

  void _setState({required KitchenBoardLoadStatus status, Object? error}) {
    if (_disposed) return;
    _status = status;
    _error = error;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _requestGeneration++;
    super.dispose();
  }
}
