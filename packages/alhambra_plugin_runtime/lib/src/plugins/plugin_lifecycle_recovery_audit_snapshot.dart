import 'plugin_lifecycle_recovery_provenance.dart';
import 'plugin_lifecycle_recovery_provenance_anchors.dart';

enum PluginRecoveryAuditSnapshotConsistency {
  sequentialWatermarks,
  coordinatedWatermarks,
  atomic,
}

final class PluginRecoveryAuditSnapshot {
  final int schemaVersion;
  final String snapshotId;
  final String chainId;
  final DateTime capturedAt;
  final DateTime expiresAt;
  final PluginRecoveryAuditSnapshotConsistency consistency;
  final int provenanceSequence;
  final String? provenanceHeadDigestAlgorithm;
  final String? provenanceHeadDigest;
  final int anchorSequence;
  final int? anchoredProvenanceSequence;
  final String? anchorHeadDigestAlgorithm;
  final String? anchorHeadDigest;
  final int keyHistorySequence;
  final String? keyHistoryHeadEventId;
  final String? keyHistoryHeadKeyId;
  final String? keyHistoryHeadAction;

  PluginRecoveryAuditSnapshot({
    this.schemaVersion = 1,
    required this.snapshotId,
    required this.chainId,
    required DateTime capturedAt,
    required DateTime expiresAt,
    required this.consistency,
    required this.provenanceSequence,
    this.provenanceHeadDigestAlgorithm,
    this.provenanceHeadDigest,
    required this.anchorSequence,
    this.anchoredProvenanceSequence,
    this.anchorHeadDigestAlgorithm,
    this.anchorHeadDigest,
    required this.keyHistorySequence,
    this.keyHistoryHeadEventId,
    this.keyHistoryHeadKeyId,
    this.keyHistoryHeadAction,
  }) : capturedAt = capturedAt.toUtc(), expiresAt = expiresAt.toUtc() {
    if (schemaVersion != 1) throw ArgumentError.value(schemaVersion, 'schemaVersion');
    if (snapshotId.trim().isEmpty || chainId.trim().isEmpty) {
      throw ArgumentError('Snapshot and chain IDs must not be blank.');
    }
    if (!this.expiresAt.isAfter(this.capturedAt)) {
      throw ArgumentError('expiresAt must be after capturedAt.');
    }
    if (provenanceSequence < 0 || anchorSequence < 0 || keyHistorySequence < 0) {
      throw ArgumentError('Snapshot watermarks must not be negative.');
    }
    if ((provenanceHeadDigestAlgorithm == null) != (provenanceHeadDigest == null) ||
        (anchorHeadDigestAlgorithm == null) != (anchorHeadDigest == null) ||
        (provenanceSequence == 0) != (provenanceHeadDigest == null) ||
        (anchorSequence == 0) != (anchoredProvenanceSequence == null) ||
        (anchorSequence == 0) != (anchorHeadDigest == null) ||\n        (keyHistorySequence == 0) != (keyHistoryHeadEventId == null) ||\n        (keyHistorySequence == 0) != (keyHistoryHeadKeyId == null) ||\n        (keyHistorySequence == 0) != (keyHistoryHeadAction == null)) {
      throw ArgumentError('Snapshot head metadata must match its watermark.');
    }
  }
}

/// Host implementations must report only consistency guarantees they enforce.
abstract interface class PluginRecoveryAuditSnapshotProvider {
  Future<PluginRecoveryAuditSnapshot> capture({
    required String snapshotId,
    required String chainId,
    required DateTime capturedAt,
    required DateTime expiresAt,
  });
}

/// Sequential read-only reference provider; it does not claim atomicity.
final class PluginRecoveryAuditSnapshotReader
    implements PluginRecoveryAuditSnapshotProvider {
  final PluginRecoveryProvenanceStore provenanceStore;
  final PluginRecoveryProvenanceAnchorStore anchorStore;
  final PluginRecoverySigningKeyHistoryStore keyHistoryStore;

  const PluginRecoveryAuditSnapshotReader({
    required this.provenanceStore,
    required this.anchorStore,
    required this.keyHistoryStore,
  });

  @override
  Future<PluginRecoveryAuditSnapshot> capture({
    required String snapshotId,
    required String chainId,
    required DateTime capturedAt,
    required DateTime expiresAt,
  }) async {
    if (chainId.trim().isEmpty) throw ArgumentError.value(chainId, 'chainId');
    final events = await provenanceStore.readAll();
    final anchors = await anchorStore.readAll(chainId);
    final keys = await keyHistoryStore.readAll();
    _validateSequence(events.map((item) => item.sequence), 'provenance');
    _validateSequence(anchors.map((item) => item.anchorSequence), 'anchor');
    _validateSequence(keys.map((item) => item.sequence), 'key history');
    final eventHead = events.isEmpty ? null : events.last;
    final anchorHead = anchors.isEmpty ? null : anchors.last;
    return PluginRecoveryAuditSnapshot(
      snapshotId: snapshotId,
      chainId: chainId,
      capturedAt: capturedAt,
      expiresAt: expiresAt,
      consistency: PluginRecoveryAuditSnapshotConsistency.sequentialWatermarks,
      provenanceSequence: events.length,
      provenanceHeadDigestAlgorithm: eventHead?.eventDigestAlgorithm,
      provenanceHeadDigest: eventHead?.eventDigest,
      anchorSequence: anchors.length,
      anchoredProvenanceSequence: anchorHead?.provenanceSequence,
      anchorHeadDigestAlgorithm: anchorHead?.headEventDigestAlgorithm,
      anchorHeadDigest: anchorHead?.headEventDigest,
      keyHistorySequence: keys.length,
      keyHistoryHeadEventId: keys.isEmpty ? null : keys.last.eventId,
      keyHistoryHeadKeyId: keys.isEmpty ? null : keys.last.keyId,
      keyHistoryHeadAction: keys.isEmpty ? null : keys.last.action.name,
    );
  }

  void _validateSequence(Iterable<int> values, String label) {
    var expected = 1;
    for (final value in values) {
      if (value != expected++) {
        throw StateError('$label history must be contiguous and sequence ordered.');
      }
    }
  }
}

enum PluginRecoveryAuditSnapshotValidationDisposition {
  valid,
  expired,
  chainIdMismatch,
  insufficientConsistency,
  provenanceAdvanced,
  provenanceRewritten,
  anchorsAdvanced,
  anchorsRewritten,
  keyHistoryAdvanced,
  keyHistoryRewritten,
}

final class PluginRecoveryAuditSnapshotValidationReport {
  final PluginRecoveryAuditSnapshotValidationDisposition disposition;
  final String snapshotId;
  final String? detail;

  const PluginRecoveryAuditSnapshotValidationReport({
    required this.disposition,
    required this.snapshotId,
    this.detail,
  });

  bool get isValid =>
      disposition == PluginRecoveryAuditSnapshotValidationDisposition.valid;
}

final class PluginRecoveryAuditSnapshotValidator {
  final PluginRecoveryAuditSnapshotProvider provider;

  const PluginRecoveryAuditSnapshotValidator({required this.provider});

  Future<PluginRecoveryAuditSnapshotValidationReport> validate({
    required PluginRecoveryAuditSnapshot snapshot,
    required DateTime now,
    PluginRecoveryAuditSnapshotConsistency minimumConsistency =
        PluginRecoveryAuditSnapshotConsistency.sequentialWatermarks,
  }) async {
    PluginRecoveryAuditSnapshotValidationReport report(
      PluginRecoveryAuditSnapshotValidationDisposition disposition, [String? detail]
    ) => PluginRecoveryAuditSnapshotValidationReport(
      disposition: disposition, snapshotId: snapshot.snapshotId, detail: detail,
    );

    if (!now.toUtc().isBefore(snapshot.expiresAt)) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.expired);
    }
    if (snapshot.consistency.index < minimumConsistency.index) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.insufficientConsistency);
    }
    final current = await provider.capture(
      snapshotId: '${snapshot.snapshotId}:validation',
      chainId: snapshot.chainId,
      capturedAt: now.toUtc(),
      expiresAt: now.toUtc().add(const Duration(seconds: 1)),
    );
    if (current.chainId != snapshot.chainId) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.chainIdMismatch);
    }
    if (current.consistency.index < minimumConsistency.index) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.insufficientConsistency);
    }
    if (current.provenanceSequence < snapshot.provenanceSequence) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.provenanceRewritten);
    }
    if (current.provenanceSequence > snapshot.provenanceSequence) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.provenanceAdvanced);
    }
    if (current.provenanceHeadDigestAlgorithm != snapshot.provenanceHeadDigestAlgorithm ||
        current.provenanceHeadDigest != snapshot.provenanceHeadDigest) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.provenanceRewritten);
    }
    if (current.anchorSequence > snapshot.anchorSequence) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.anchorsAdvanced);
    }
    if (current.anchorSequence < snapshot.anchorSequence ||
        current.anchoredProvenanceSequence != snapshot.anchoredProvenanceSequence ||
        current.anchorHeadDigestAlgorithm != snapshot.anchorHeadDigestAlgorithm ||
        current.anchorHeadDigest != snapshot.anchorHeadDigest) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.anchorsRewritten);
    }
    if (current.keyHistorySequence > snapshot.keyHistorySequence) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.keyHistoryAdvanced);
    }
    if (current.keyHistorySequence < snapshot.keyHistorySequence ||
        current.keyHistoryHeadEventId != snapshot.keyHistoryHeadEventId ||
        current.keyHistoryHeadKeyId != snapshot.keyHistoryHeadKeyId ||
        current.keyHistoryHeadAction != snapshot.keyHistoryHeadAction) {
      return report(PluginRecoveryAuditSnapshotValidationDisposition.keyHistoryRewritten);
    }
    return report(PluginRecoveryAuditSnapshotValidationDisposition.valid);
  }
}
