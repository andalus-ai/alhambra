import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:test/test.dart';

void main() {
  late LayoutCollaborationEventCursor cursor;

  setUp(() => cursor = LayoutCollaborationEventCursor());

  test('requires an authoritative snapshot checkpoint', () {
    expect(
      cursor.observe(sequence: 1, changeId: 'c1'),
      LayoutCollaborationCursorDisposition.uninitialized,
    );
    expect(cursor.lastSequence, isNull);
  });

  test('accepts only the next sequence and advances monotonically', () {
    cursor.establishSnapshotCheckpoint(4);
    expect(
      cursor.observe(sequence: 5, changeId: 'c5'),
      LayoutCollaborationCursorDisposition.accepted,
    );
    expect(cursor.lastSequence, 5);
  });

  test('does not advance across a gap', () {
    cursor.establishSnapshotCheckpoint(4);
    expect(
      cursor.observe(sequence: 6, changeId: 'c6'),
      LayoutCollaborationCursorDisposition.gap,
    );
    expect(cursor.lastSequence, 4);
  });

  test('recognizes duplicates anywhere in the retained event window', () {
    cursor.establishSnapshotCheckpoint(4);
    expect(cursor.observe(sequence: 5, changeId: 'c5'),
        LayoutCollaborationCursorDisposition.accepted);
    expect(cursor.observe(sequence: 6, changeId: 'c6'),
        LayoutCollaborationCursorDisposition.accepted);
    expect(cursor.observe(sequence: 5, changeId: 'c5'),
        LayoutCollaborationCursorDisposition.duplicate);
    expect(cursor.observe(sequence: 5, changeId: 'different'),
        LayoutCollaborationCursorDisposition.outOfOrder);
    expect(cursor.observe(sequence: 3, changeId: 'old'),
        LayoutCollaborationCursorDisposition.outOfOrder);
  });

  test('evicts duplicate identity history at the configured bound', () {
    final bounded = LayoutCollaborationEventCursor(maxRememberedEvents: 2)
      ..establishSnapshotCheckpoint(0);
    for (var sequence = 1; sequence <= 3; sequence++) {
      expect(
        bounded.observe(sequence: sequence, changeId: 'c$sequence'),
        LayoutCollaborationCursorDisposition.accepted,
      );
    }
    expect(bounded.observe(sequence: 1, changeId: 'c1'),
        LayoutCollaborationCursorDisposition.outOfOrder);
    expect(bounded.observe(sequence: 2, changeId: 'c2'),
        LayoutCollaborationCursorDisposition.duplicate);
  });

  test('checkpoint resets duplicate history without moving backwards', () {
    cursor.establishSnapshotCheckpoint(4);
    cursor.observe(sequence: 5, changeId: 'c5');
    cursor.establishSnapshotCheckpoint(8);
    expect(cursor.observe(sequence: 5, changeId: 'c5'),
        LayoutCollaborationCursorDisposition.outOfOrder);
    expect(cursor.lastSequence, 8);
    expect(() => cursor.establishSnapshotCheckpoint(7), throwsStateError);
  });

  test('rejects invalid checkpoints and event envelopes', () {
    expect(() => cursor.establishSnapshotCheckpoint(-1), throwsArgumentError);
    expect(() => LayoutCollaborationEventCursor(maxRememberedEvents: 0),
        throwsArgumentError);
    cursor.establishSnapshotCheckpoint(0);
    expect(() => cursor.observe(sequence: 0, changeId: 'c0'),
        throwsArgumentError);
    expect(() => cursor.observe(sequence: 1, changeId: '  '),
        throwsArgumentError);
  });
}
