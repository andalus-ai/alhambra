import 'package:alhambra_core/alhambra_core.dart';
import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';

/// Domain event emitted only when the semantic health state of a plugin host
/// changes. Snapshot timestamps and human-readable summaries are excluded from
/// transition identity.
final class PluginHostHealthChangedEvent implements DomainEvent {
  static const String eventType = 'plugin_host.health_changed';

  @override
  final String type = eventType;

  @override
  final DateTime occurredAt;

  /// Monotonic within one publisher instance; not a distributed sequence.
  final String eventId;

  /// Monotonic within one publisher instance; not a distributed sequence.
  final int sequence;

  final PluginHostHealthSnapshot previous;
  final PluginHostHealthSnapshot current;

  PluginHostHealthChangedEvent({
    required this.occurredAt,
    required this.eventId,
    required this.sequence,
    required this.previous,
    required this.current,
  }) {
    if (eventId.trim().isEmpty) {
      throw ArgumentError.value(eventId, 'eventId', 'Must not be empty');
    }
    if (sequence < 1) {
      throw ArgumentError.value(sequence, 'sequence', 'Must be positive');
    }
  }
}
