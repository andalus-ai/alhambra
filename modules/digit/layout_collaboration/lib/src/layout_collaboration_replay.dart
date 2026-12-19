import 'layout_collaboration_gateway.dart';

/// Whether the host can still provide a complete replay from the requested cursor.
enum LayoutCollaborationReplayStatus {
  available,
  unavailable,
}

/// A bounded, contiguous replay result for one document event stream.
///
/// [highWatermark] is sampled atomically with the replay window. When status is
/// [LayoutCollaborationReplayStatus.available], events must contain every
/// sequence in (requestedAfterSequence, highWatermark], in order. An empty
/// range is valid when both values are equal. When replay is unavailable, the
/// host returns no partial events; the caller must load a new authoritative
/// snapshot/checkpoint pair instead.
final class LayoutCollaborationReplayResult {
  LayoutCollaborationReplayResult({
    required this.requestedAfterSequence,
    required this.highWatermark,
    required this.status,
    required List<LayoutCollaborationSequencedEvent> events,
  }) : events = List.unmodifiable(events) {
    if (requestedAfterSequence < 0) {
      throw ArgumentError.value(requestedAfterSequence, 'requestedAfterSequence');
    }
    if (highWatermark < requestedAfterSequence) {
      throw ArgumentError.value(highWatermark, 'highWatermark');
    }
    if (status == LayoutCollaborationReplayStatus.unavailable && events.isNotEmpty) {
      throw ArgumentError('Unavailable replay must not return partial events.');
    }
    if (status == LayoutCollaborationReplayStatus.available) {
      var expected = requestedAfterSequence + 1;
      for (final event in events) {
        if (event.sequence != expected || event.change.changeId.trim().isEmpty) {
          throw ArgumentError('Available replay must be contiguous with nonblank change IDs.');
        }
        expected++;
      }
      if (expected - 1 != highWatermark) {
        throw ArgumentError('Available replay must cover the complete range through highWatermark.');
      }
    }
  }

  final int requestedAfterSequence;
  final int highWatermark;
  final LayoutCollaborationReplayStatus status;
  final List<LayoutCollaborationSequencedEvent> events;

  bool get isAvailable => status == LayoutCollaborationReplayStatus.available;
}

/// Optional host port for bounded recovery of a sequenced event stream.
///
/// Hosts must return either the complete contiguous range after the requested
/// cursor through an atomically sampled high-watermark, or an explicit
/// unavailable result with no partial events. Retention policy, authorization,
/// storage and replay/live handoff remain host responsibilities.
abstract interface class LayoutReplayableCollaborationGateway
    implements LayoutSequencedCollaborationGateway {
  Future<LayoutCollaborationReplayResult> replaySequencedChanges(
    String documentId, {
    required int afterSequence,
  });
}
