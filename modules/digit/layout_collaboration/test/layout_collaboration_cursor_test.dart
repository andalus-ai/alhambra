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

  test('distinguishes exact duplicates from stale or conflicting events', () {
    cursor.establishSnapshotCheckpoint(4);
    expect(
      cursor.observe(sequence: 5, changeId: 'c5'),
      LayoutCollaborationCursorDisposition.accepted,
    );
    expect(
      cursor.observe(sequence: 5, changeId: 'c5'),
      LayoutCollaborationCursorDisposition.duplicate,
    );
    expect(
      cursor.observe(sequence: 5, changeId: 'different'),
      LayoutCollaborationCursorDisposition.outOfOrder,
    );
    expect(
      cursor.observe(sequence: 3, changeId: 'old'),
      LayoutCollaborationCursorDisposition.outOfOrder,
    );
  });

  test('rejects invalid and backward snapshot checkpoints', () {
    expect(() => cursor.establishSnapshotCheckpoint(-1), throwsArgumentError);
    cursor.establishSnapshotCheckpoint(8);
    expect(() => cursor.establishSnapshotCheckpoint(7), throwsStateError);
  });
}
