import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:test/test.dart';

void main() {
  test('accepts a complete contiguous replay window', () {
    final result = LayoutCollaborationReplayResult(
      requestedAfterSequence: 4,
      highWatermark: 6,
      status: LayoutCollaborationReplayStatus.available,
      events: [
        (sequence: 5, changeId: 'five'),
        (sequence: 6, changeId: 'six'),
      ],
    );

    expect(result.isAvailable, isTrue);
    expect(result.events, hasLength(2));
  });

  test('accepts an empty replay when already at the high-watermark', () {
    final result = LayoutCollaborationReplayResult(
      requestedAfterSequence: 6,
      highWatermark: 6,
      status: LayoutCollaborationReplayStatus.available,
      events: const [],
    );

    expect(result.events, isEmpty);
  });

  test('requires explicit unavailable outcome without partial events', () {
    final result = LayoutCollaborationReplayResult(
      requestedAfterSequence: 4,
      highWatermark: 9,
      status: LayoutCollaborationReplayStatus.unavailable,
      events: const [],
    );

    expect(result.isAvailable, isFalse);
    expect(
      () => LayoutCollaborationReplayResult(
        requestedAfterSequence: 4,
        highWatermark: 9,
        status: LayoutCollaborationReplayStatus.unavailable,
        events: [(sequence: 5, changeId: 'partial')],
      ),
      throwsArgumentError,
    );
  });

  test('rejects gaps, reordered events and incomplete high-watermark coverage', () {
    LayoutCollaborationReplayResult create(
      List<({int sequence, String changeId})> events, {
      int highWatermark = 6,
    }) =>
        LayoutCollaborationReplayResult(
          requestedAfterSequence: 4,
          highWatermark: highWatermark,
          status: LayoutCollaborationReplayStatus.available,
          events: events,
        );

    expect(
      () => create([(sequence: 5, changeId: 'five'), (sequence: 7, changeId: 'seven')]),
      throwsArgumentError,
    );
    expect(
      () => create([(sequence: 6, changeId: 'six'), (sequence: 5, changeId: 'five')]),
      throwsArgumentError,
    );
    expect(
      () => create([(sequence: 5, changeId: 'five')]),
      throwsArgumentError,
    );
  });

  test('rejects invalid cursors and blank change IDs', () {
    expect(
      () => LayoutCollaborationReplayResult(
        requestedAfterSequence: -1,
        highWatermark: 0,
        status: LayoutCollaborationReplayStatus.available,
        events: const [],
      ),
      throwsArgumentError,
    );
    expect(
      () => LayoutCollaborationReplayResult(
        requestedAfterSequence: 0,
        highWatermark: 1,
        status: LayoutCollaborationReplayStatus.available,
        events: [(sequence: 1, changeId: ' ')],
      ),
      throwsArgumentError,
    );
  });
}
