/// Result of checking one host-assigned, per-document event sequence.
enum LayoutCollaborationCursorDisposition {
  accepted,
  duplicate,
  gap,
  outOfOrder,
  uninitialized,
}

/// A snapshot-bound cursor for a document's authoritative change stream.
///
/// The host supplies the sequence and establishes the cursor from an
/// authoritative snapshot. This class never invents sequence numbers, infers
/// ordering from timestamps, or advances across a gap. It remembers a bounded
/// window of accepted sequence/change-ID pairs so retries of older events can
/// be distinguished from conflicting or stale events.
final class LayoutCollaborationEventCursor {
  LayoutCollaborationEventCursor({this.maxRememberedEvents = 512}) {
    if (maxRememberedEvents <= 0) {
      throw ArgumentError.value(maxRememberedEvents, 'maxRememberedEvents');
    }
  }

  final int maxRememberedEvents;
  int? _lastSequence;
  final Map<int, String> _acceptedChangeIds = <int, String>{};

  int? get lastSequence => _lastSequence;

  /// Establishes the exact sequence represented by an authoritative snapshot.
  ///
  /// Call only after the host has atomically loaded the snapshot and its
  /// corresponding stream checkpoint. Re-establishing a lower checkpoint is
  /// rejected. A new checkpoint resets duplicate history because the snapshot
  /// supersedes the previously observed stream window.
  void establishSnapshotCheckpoint(int sequence) {
    if (sequence < 0) {
      throw ArgumentError.value(sequence, 'sequence');
    }
    final current = _lastSequence;
    if (current != null && sequence < current) {
      throw StateError('Snapshot checkpoint cannot move backwards.');
    }
    _lastSequence = sequence;
    _acceptedChangeIds.clear();
  }

  /// Observes a host-assigned event sequence without advancing on gaps.
  LayoutCollaborationCursorDisposition observe({
    required int sequence,
    required String changeId,
  }) {
    if (sequence <= 0 || changeId.trim().isEmpty) {
      throw ArgumentError('A positive sequence and nonblank change ID are required.');
    }
    final current = _lastSequence;
    if (current == null) {
      return LayoutCollaborationCursorDisposition.uninitialized;
    }
    if (sequence <= current) {
      final acceptedId = _acceptedChangeIds[sequence];
      if (acceptedId != null && acceptedId == changeId) {
        return LayoutCollaborationCursorDisposition.duplicate;
      }
      return LayoutCollaborationCursorDisposition.outOfOrder;
    }
    if (sequence != current + 1) {
      return LayoutCollaborationCursorDisposition.gap;
    }

    _lastSequence = sequence;
    _acceptedChangeIds[sequence] = changeId;
    while (_acceptedChangeIds.length > maxRememberedEvents) {
      _acceptedChangeIds.remove(_acceptedChangeIds.keys.first);
    }
    return LayoutCollaborationCursorDisposition.accepted;
  }
}
