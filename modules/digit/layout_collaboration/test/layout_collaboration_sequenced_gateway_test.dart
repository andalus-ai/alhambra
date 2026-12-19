import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:alhambra_layout_core/layout_core.dart';
import 'package:test/test.dart';

void main() {
  test('sequenced snapshot requires a nonnegative checkpoint', () {
    final presence = LayoutPresenceSnapshot(
      documentId: 'doc-1',
      capturedAt: DateTime.utc(2026),
      participants: const [],
    );

    expect(
      LayoutCollaborationSequencedSnapshot(
        presence: presence,
        eventCheckpoint: 0,
      ).eventCheckpoint,
      0,
    );
    expect(
      () => LayoutCollaborationSequencedSnapshot(
        presence: presence,
        eventCheckpoint: -1,
      ),
      throwsArgumentError,
    );
  });

  test('sequenced event requires a positive host sequence', () {
    final change = LayoutCollaborationChange(
      changeId: 'change-1',
      kind: LayoutCollaborationChangeKind.leaseChanged,
      asset: const LayoutMetadataAssetReference(
        assetId: 'asset-1',
        version: 1,
      ),
      actorParticipantId: 'participant-1',
      actorSessionId: 'session-1',
      occurredAt: DateTime.utc(2026),
    );

    expect(
      LayoutCollaborationSequencedEvent(
        sequence: 1,
        change: change,
      ).sequence,
      1,
    );
    expect(
      () => LayoutCollaborationSequencedEvent(
        sequence: 0,
        change: change,
      ),
      throwsArgumentError,
    );
  });
}
