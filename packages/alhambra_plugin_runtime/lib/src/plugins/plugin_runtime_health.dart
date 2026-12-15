/// Product-neutral lifecycle and health projection for plugin runtimes.
///
/// This registry observes lifecycle transitions; it does not activate/deactivate
/// plugins or replace PluginManager. Hosts and coordinators report transitions.
enum PluginRuntimeHealthState {
  discovered,
  validated,
  starting,
  active,
  degraded,
  stopping,
  stopped,
  failed,
}

class PluginRuntimeTransition {
  final String pluginId;
  final PluginRuntimeHealthState previous;
  final PluginRuntimeHealthState current;
  final DateTime occurredAt;
  final String? reason;

  const PluginRuntimeTransition({
    required this.pluginId,
    required this.previous,
    required this.current,
    required this.occurredAt,
    this.reason,
  });
}

class PluginRuntimeHealthSnapshot {
  final String pluginId;
  final PluginRuntimeHealthState state;
  final DateTime updatedAt;
  final String? reason;
  final int transitionCount;

  const PluginRuntimeHealthSnapshot({
    required this.pluginId,
    required this.state,
    required this.updatedAt,
    this.reason,
    required this.transitionCount,
  });
}

/// Validates and records lifecycle state reported by the host.
///
/// The registry is deliberately synchronous and in-memory. Persistence,
/// event delivery, health probes, and restart policy belong to host adapters.
class PluginRuntimeHealthRegistry {
  final Map<String, PluginRuntimeHealthSnapshot> _snapshots = {};
  final List<PluginRuntimeTransition> _history = [];

  Map<String, PluginRuntimeHealthSnapshot> get snapshots =>
      Map.unmodifiable(_snapshots);

  List<PluginRuntimeTransition> get history =>
      List.unmodifiable(_history);

  PluginRuntimeHealthSnapshot? snapshotOf(String pluginId) =>
      _snapshots[pluginId.trim()];

  PluginRuntimeTransition transition({
    required String pluginId,
    required PluginRuntimeHealthState next,
    DateTime? at,
    String? reason,
  }) {
    final id = pluginId.trim();
    if (id.isEmpty) {
      throw ArgumentError.value(pluginId, 'pluginId', 'must not be empty');
    }

    final timestamp = at ?? DateTime.now().toUtc();
    final previousSnapshot = _snapshots[id];
    final previous = previousSnapshot?.state ?? PluginRuntimeHealthState.discovered;

    if (!_allowed(previous, next)) {
      throw PluginRuntimeTransitionException(
        pluginId: id,
        from: previous,
        to: next,
      );
    }

    final event = PluginRuntimeTransition(
      pluginId: id,
      previous: previous,
      current: next,
      occurredAt: timestamp,
      reason: reason,
    );
    _history.add(event);
    _snapshots[id] = PluginRuntimeHealthSnapshot(
      pluginId: id,
      state: next,
      updatedAt: timestamp,
      reason: reason,
      transitionCount: (previousSnapshot?.transitionCount ?? 0) + 1,
    );
    return event;
  }

  /// Seeds a state observed by the host when no lifecycle history is available.
  ///
  /// Unlike [transition], this does not invent preceding lifecycle events.
  /// It is intended for adapters that attach to an already-running runtime.
  PluginRuntimeHealthSnapshot observe({
    required String pluginId,
    required PluginRuntimeHealthState state,
    DateTime? at,
    String? reason,
  }) {
    final id = pluginId.trim();
    if (id.isEmpty) {
      throw ArgumentError.value(pluginId, 'pluginId', 'must not be empty');
    }
    final existing = _snapshots[id];
    if (existing != null) return existing;
    final snapshot = PluginRuntimeHealthSnapshot(
      pluginId: id,
      state: state,
      updatedAt: at ?? DateTime.now().toUtc(),
      reason: reason ?? 'Observed existing runtime state',
      transitionCount: 0,
    );
    _snapshots[id] = snapshot;
    return snapshot;
  }

  /// Replaces a stale projection with an authoritative host observation.
  ///
  /// Reconciliation is not a lifecycle event: it does not append to history or
  /// increment [PluginRuntimeHealthSnapshot.transitionCount]. Historical
  /// transitions remain available for diagnostics.
  PluginRuntimeHealthSnapshot synchronize({
    required String pluginId,
    required PluginRuntimeHealthState state,
    DateTime? at,
    String? reason,
  }) {
    final id = pluginId.trim();
    if (id.isEmpty) {
      throw ArgumentError.value(pluginId, 'pluginId', 'must not be empty');
    }
    final previous = _snapshots[id];
    final snapshot = PluginRuntimeHealthSnapshot(
      pluginId: id,
      state: state,
      updatedAt: at ?? DateTime.now().toUtc(),
      reason: reason ?? 'Reconciled from authoritative PluginManager state',
      transitionCount: previous?.transitionCount ?? 0,
    );
    _snapshots[id] = snapshot;
    return snapshot;
  }

  /// Remove projection state only; this does not perform plugin cleanup.
  void forget(String pluginId) {
    final id = pluginId.trim();
    if (id.isEmpty) return;
    _snapshots.remove(id);
  }

  bool _allowed(PluginRuntimeHealthState from, PluginRuntimeHealthState to) {
    if (from == to) return true;
    return switch (from) {
      PluginRuntimeHealthState.discovered =>
        to == PluginRuntimeHealthState.validated ||
            to == PluginRuntimeHealthState.failed ||
            to == PluginRuntimeHealthState.stopped,
      PluginRuntimeHealthState.validated =>
        to == PluginRuntimeHealthState.starting ||
            to == PluginRuntimeHealthState.failed ||
            to == PluginRuntimeHealthState.stopped,
      PluginRuntimeHealthState.starting =>
        to == PluginRuntimeHealthState.active ||
            to == PluginRuntimeHealthState.degraded ||
            to == PluginRuntimeHealthState.failed ||
            to == PluginRuntimeHealthState.stopping,
      PluginRuntimeHealthState.active =>
        to == PluginRuntimeHealthState.degraded ||
            to == PluginRuntimeHealthState.stopping ||
            to == PluginRuntimeHealthState.failed,
      PluginRuntimeHealthState.degraded =>
        to == PluginRuntimeHealthState.active ||
            to == PluginRuntimeHealthState.stopping ||
            to == PluginRuntimeHealthState.failed,
      PluginRuntimeHealthState.stopping =>
        to == PluginRuntimeHealthState.stopped ||
            to == PluginRuntimeHealthState.failed,
      PluginRuntimeHealthState.stopped =>
        to == PluginRuntimeHealthState.discovered,
      PluginRuntimeHealthState.failed =>
        to == PluginRuntimeHealthState.discovered ||
            to == PluginRuntimeHealthState.starting ||
            to == PluginRuntimeHealthState.stopping,
    };
  }
}

class PluginRuntimeTransitionException implements Exception {
  final String pluginId;
  final PluginRuntimeHealthState from;
  final PluginRuntimeHealthState to;

  const PluginRuntimeTransitionException({
    required this.pluginId,
    required this.from,
    required this.to,
  });

  @override
  String toString() =>
      'Invalid plugin lifecycle transition for "$pluginId": $from -> $to';
}
