import 'package:flutter_test/flutter_test.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';

final class _Digest implements PluginLifecycleRecoveryJobDigestProvider {
  @override
  Future<String> digest({
    required String algorithm,
    required String canonicalPayload,
  }) async => '$algorithm:${canonicalPayload.length}';
}

final class _SignatureVerifier
    implements PluginRecoveryArchivePackageSignatureVerifier {
  @override
  Future<bool> verify({
    required String algorithm,
    required String keyId,
    required String canonicalPayload,
    required String signature,
  }) async => false;
}

void main() {
  group('PluginRecoverySnapshotBoundAuditReporter', () {
    test('generates and encodes a report bound to the supplied snapshot', () async {
      final provenance = InMemoryPluginRecoveryProvenanceStore();
      final anchors = InMemoryPluginRecoveryProvenanceAnchorStore();
      final keys = InMemoryPluginRecoverySigningKeyHistoryStore();
      final provider = PluginRecoveryAuditSnapshotReader(
        provenanceStore: provenance,
        anchorStore: anchors,
        keyHistoryStore: keys,
      );
      final snapshot = await provider.capture(
        snapshotId: 'audit-snapshot-1',
        chainId: 'chain-a',
        capturedAt: DateTime.utc(2026, 1, 1),
        expiresAt: DateTime.utc(2026, 1, 2),
      );
      final reporter = PluginRecoveryProvenanceAuditReporter(
        chainId: 'chain-a',
        provenanceStore: provenance,
        chainVerifier: PluginRecoveryProvenanceVerifier(
          store: provenance,
          digestProvider: _Digest(),
        ),
        anchorVerifier: PluginRecoveryProvenanceAnchorVerifier(
          chainId: 'chain-a',
          provenanceStore: provenance,
          anchorStore: anchors,
          signatureVerifier: _SignatureVerifier(),
        ),
        keyInspector: PluginRecoverySigningKeyHistoryInspector(store: keys),
      );
      final bound = await PluginRecoverySnapshotBoundAuditReporter(
        reporter: reporter,
        validator: PluginRecoveryAuditSnapshotValidator(provider: provider),
        clock: () => DateTime.utc(2026, 1, 1, 12),
      ).generate(snapshot: snapshot);

      expect(bound.snapshot.snapshotId, 'audit-snapshot-1');
      expect(bound.report.chainId, 'chain-a');
      expect(bound.report.latestSequence, snapshot.provenanceSequence);
      final encoded = const PluginRecoveryBoundAuditReportCodec().encode(bound);
      expect(encoded, contains('"snapshotId":"audit-snapshot-1"'));
      expect(encoded, contains('"consistency":"sequentialWatermarks"'));
      expect(encoded, contains('"chainId":"chain-a"'));
    });

    test('rejects an expired snapshot before generating a report', () async {
      final provenance = InMemoryPluginRecoveryProvenanceStore();
      final anchors = InMemoryPluginRecoveryProvenanceAnchorStore();
      final keys = InMemoryPluginRecoverySigningKeyHistoryStore();
      final provider = PluginRecoveryAuditSnapshotReader(
        provenanceStore: provenance,
        anchorStore: anchors,
        keyHistoryStore: keys,
      );
      final snapshot = await provider.capture(
        snapshotId: 'expired-snapshot',
        chainId: 'chain-a',
        capturedAt: DateTime.utc(2026, 1, 1),
        expiresAt: DateTime.utc(2026, 1, 2),
      );
      final reporter = PluginRecoveryProvenanceAuditReporter(
        chainId: 'chain-a',
        provenanceStore: provenance,
        chainVerifier: PluginRecoveryProvenanceVerifier(
          store: provenance,
          digestProvider: _Digest(),
        ),
        anchorVerifier: PluginRecoveryProvenanceAnchorVerifier(
          chainId: 'chain-a',
          provenanceStore: provenance,
          anchorStore: anchors,
          signatureVerifier: _SignatureVerifier(),
        ),
        keyInspector: PluginRecoverySigningKeyHistoryInspector(store: keys),
      );
      final guarded = PluginRecoverySnapshotBoundAuditReporter(
        reporter: reporter,
        validator: PluginRecoveryAuditSnapshotValidator(provider: provider),
        clock: () => DateTime.utc(2026, 1, 2),
      );
      await expectLater(
        guarded.generate(snapshot: snapshot),
        throwsA(isA<PluginRecoveryAuditSnapshotRejected>()),
      );
    });
  });
}
