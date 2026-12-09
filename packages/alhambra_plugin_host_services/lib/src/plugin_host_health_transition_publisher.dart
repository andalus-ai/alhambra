import 'dart:async';
import 'dart:convert';

import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_services/alhambra_services.dart';

import 'plugin_host_health_changed_event.dart';

/// Compares successive snapshots and publishes semantic health transitions.
///
/// The first snapshot establishes a baseline and emits no event. Calls are
/// serialized in invocation order. The previous snapshot advances only after
/// successful publication, so a failed publish is retried by the next
/// observation. This is an in-process helper, not a durable outbox.
final class PluginHostHealthTransitionPublisher {
  final EventBus eventBus;
  final String Function() eventIdGenerator;

  PluginHostHealthSnapshot? _previous;
  int _sequence = 0;
  Future<void> _tail = Future<void>.value();
  bool _closed = false;

  PluginHostHealthTransitionPublisher({
    required this.eventBus,
    required this.eventIdGenerator,
  });

  int get lastPublishedSequence => _sequence;

  Future<PluginHostHealthChangedEvent?> observe(
    PluginHostHealthSnapshot snapshot,
  ) {
    if (_closed) {
      return Future<PluginHostHealthChangedEvent?>.error(
        StateError('Health transition publisher is closed'),
      );
    }

    final operation = _tail.then<PluginHostHealthChangedEvent?>((_) async {
      final previous = _previous;
      if (previous == null) {
        _previous = snapshot;
        return null;
      }

      if (_fingerprint(previous) == _fingerprint(snapshot)) {
        // Refresh the baseline so event payloads always reference the latest
        // observed snapshot, even when only summaries/timestamps changed.
        _previous = snapshot;
        return null;
      }

      final eventId = eventIdGenerator();
      final event = PluginHostHealthChangedEvent(
        eventId: eventId,
        occurredAt: snapshot.capturedAt,
        sequence: _sequence + 1,
        previous: previous,
        current: snapshot,
      );

      // Publish before advancing state. On failure, the next observation
      // compares against the last successfully published state.
      await eventBus.publish<PluginHostHealthChangedEvent>(event);
      _sequence = event.sequence;
      _previous = snapshot;
      return event;
    });

    // Keep the serialization chain usable after a failed operation while
    // returning the original failure to the caller.
    _tail = operation.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return operation;
  }

  /// Stops accepting observations. Does not close the host-owned EventBus.
  Future<void> close() async {
    _closed = true;
    await _tail;
  }

  String _fingerprint(PluginHostHealthSnapshot snapshot) {
    final plugins = snapshot.plugins.toList()
      ..sort((a, b) => a.pluginId.compareTo(b.pluginId));
    final contributors = snapshot.contributors.toList()
      ..sort((a, b) => a.id.compareTo(b.id));

    // JSON encoding makes arbitrary IDs unambiguous even if they contain
    // separators or newlines.
    return jsonEncode([
      snapshot.lifecycleState.name,
      snapshot.live,
      snapshot.ready,
      snapshot.status.name,
      plugins
          .map((plugin) => [
                plugin.pluginId,
                plugin.requirement.name,
                plugin.state?.name ?? 'unknown',
                plugin.status.name,
              ])
          .toList(),
      contributors
          .map((contributor) => [
                contributor.id,
                contributor.status.name,
              ])
          .toList(),
    ]);
  }
}
