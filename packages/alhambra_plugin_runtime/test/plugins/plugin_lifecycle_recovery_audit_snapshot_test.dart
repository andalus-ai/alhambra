import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PluginRecoveryAuditSnapshotReader', () {
    test('captures watermarks without claiming atomicity', () async {
      final reader = PluginRecoveryAuditSnapshotReader(
        provenanceStore: InMemoryPluginRecoveryProvenanceStore(),
        anchorStore: InMemoryPluginRecoveryProvenanceAnchorStore(),
        keyHistoryStore: InMemoryPluginRecoverySigningKeyHistoryStore(),
      );
      final snapshot = await reader.capture(
        snapshotId: 'snapshot-1',
        chainId: 'chain-a',
        capturedAt: DateTime.utc(2026, 1, 1),
        expiresAt: DateTime.utc(2026, 1, 2),
      );
      expect(snapshot.provenanceSequence, 0);
      expect(snapshot.anchorSequence, 0);
      expect(snapshot.keyHistorySequence, 0);
      expect(snapshot.consistency,
          PluginRecoveryAuditSnapshotConsistency.sequentialWatermarks);
    });

    test('rejects invalid snapshot metadata', () {
      expect(() => PluginRecoveryAuditSnapshot(
        snapshotId: 'snapshot',
        chainId: 'chain-a',
        capturedAt: DateTime.utc(2026, 1, 2),
        expiresAt: DateTime.utc(2026, 1, 1),
        consistency: PluginRecoveryAuditSnapshotConsistency.atomic,
        provenanceSequence: 0,
        anchorSequence: 0,
        keyHistorySequence: 0,
      ), throwsArgumentError);
    });
  });

  group('PluginRecoveryAuditSnapshotValidator', () {
    test('accepts unchanged snapshot and rejects expiry', () async {
      final provider = PluginRecoveryAuditSnapshotReader(
        provenanceStore: InMemoryPluginRecoveryProvenanceStore(),
        anchorStore: InMemoryPluginRecoveryProvenanceAnchorStore(),
        keyHistoryStore: InMemoryPluginRecoverySigningKeyHistoryStore(),
      );
      final snapshot = await provider.capture(
        snapshotId: 'snapshot-2',
        chainId: 'chain-a',
        capturedAt: DateTime.utc(2026, 1, 1),
        expiresAt: DateTime.utc(2026, 1, 2),
      );
      final validator = PluginRecoveryAuditSnapshotValidator(provider: provider);
      expect((await validator.validate(
        snapshot: snapshot, now: DateTime.utc(2026, 1, 1, 12),
      )).isValid, isTrue);
      expect((await validator.validate(
        snapshot: snapshot, now: DateTime.utc(2026, 1, 2),
      )).disposition, PluginRecoveryAuditSnapshotValidationDisposition.expired);
    });


    test('detects provenance advancement after capture', () async {
      final provenance = InMemoryPluginRecoveryProvenanceStore();
      final provider = PluginRecoveryAuditSnapshotReader(
        provenanceStore: provenance,
        anchorStore: InMemoryPluginRecoveryProvenanceAnchorStore(),
        keyHistoryStore: InMemoryPluginRecoverySigningKeyHistoryStore(),
      );
      final snapshot = await provider.capture(
        snapshotId: 'snapshot-advanced',
        chainId: 'chain-a',
        capturedAt: DateTime.utc(2026, 1, 1),
        expiresAt: DateTime.utc(2026, 1, 2),
      );
      final event = PluginRecoveryProvenanceEvent(
        eventId: 'event-1',
        sequence: 1,
        action: PluginRecoveryProvenanceAction.exported,
        occurredAt: DateTime.utc(2026, 1, 1),
        sourceDeploymentId: 'deployment-a',
        packageId: 'package-a',
        packageDigestAlgorithm: 'test',
        packageDigest: 'package-digest',
        eventDigestAlgorithm: 'test',
        eventDigest: 'event-digest',
      );
      expect(await provenance.appendIfHeadMatches(
        expectedSequence: 0,
        expectedHeadDigest: null,
        event: event,
      ), isTrue);
      final result = await PluginRecoveryAuditSnapshotValidator(provider: provider)
          .validate(snapshot: snapshot, now: DateTime.utc(2026, 1, 1, 12));
      expect(result.disposition,
          PluginRecoveryAuditSnapshotValidationDisposition.provenanceAdvanced);
    });

    test('rejects a weaker consistency level', () async {
      final provider = PluginRecoveryAuditSnapshotReader(
        provenanceStore: InMemoryPluginRecoveryProvenanceStore(),
        anchorStore: InMemoryPluginRecoveryProvenanceAnchorStore(),
        keyHistoryStore: InMemoryPluginRecoverySigningKeyHistoryStore(),
      );
      final snapshot = await provider.capture(
        snapshotId: 'snapshot-3',
        chainId: 'chain-a',
        capturedAt: DateTime.utc(2026, 1, 1),
        expiresAt: DateTime.utc(2026, 1, 2),
      );
      final report = await PluginRecoveryAuditSnapshotValidator(provider: provider)
          .validate(
        snapshot: snapshot,
        now: DateTime.utc(2026, 1, 1, 12),
        minimumConsistency: PluginRecoveryAuditSnapshotConsistency.atomic,
      );
      expect(report.disposition,
          PluginRecoveryAuditSnapshotValidationDisposition.insufficientConsistency);
    });
  });
}
