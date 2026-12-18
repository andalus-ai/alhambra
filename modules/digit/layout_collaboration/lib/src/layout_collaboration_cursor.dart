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
/// ordering from timestamps, or advances across a gap.
final class LayoutCollaborationEventCursor {
  int? _lastSequence;
  String? _lastChangeId;

  int? get lastSequence => _lastSequence;

  /// Establishes the exact sequence represented by an authoritative snapshot.
  ///
  /// Call only after the host has atomically loaded the snapshot and its
  /// corresponding stream checkpoint. Re-establishing a lower checkpoint is
  /// rejected to prevent accidental rollback.
  void establishSnapshotCheckpoint(int sequence) {
    if (sequence < 0) {
      throw ArgumentError.value(sequence, 'sequence');
    }
    final current = _lastSequence;
    if (current != null && sequence < current) {
      throw StateError('Snapshot checkpoint cannot move backwards.');
    }
    _lastSequence = sequence;
    _lastChangeId = null;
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
    if (sequence == current && changeId == _lastChangeId) {
      return LayoutCollaborationCursorDisposition.duplicate;
    }
    if (sequence <= current) {
      return LayoutCollaborationCursorDisposition.outOfOrder;
    }
    if (sequence != current + 1) {
      return LayoutCollaborationCursorDisposition.gap;
    }
    _lastSequence = sequence;
    _lastChangeId = changeId;
    return LayoutCollaborationCursorDisposition.accepted;
  }
}
