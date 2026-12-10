import 'dart:convert';

import 'plugin_lifecycle_recovery_provenance_observability.dart';
import 'plugin_lifecycle_recovery_audit_snapshot.dart';

final class PluginRecoveryBoundAuditReport {
  final PluginRecoveryAuditSnapshot snapshot;
  final PluginRecoveryProvenanceAuditReport report;

  const PluginRecoveryBoundAuditReport({
    required this.snapshot,
    required this.report,
  }) {
    if (snapshot.chainId != report.chainId) {
      throw ArgumentError('Report chain ID must match its audit snapshot.');
    }
    if (report.generatedAt.isBefore(snapshot.capturedAt) ||
        !report.generatedAt.isBefore(snapshot.expiresAt)) {
      throw ArgumentError('Report generation time must fall within snapshot lifetime.');
    }
    if (report.latestSequence != snapshot.provenanceSequence) {
      throw ArgumentError('Report provenance sequence must match its snapshot.');
    }
  }
}

/// Thrown when a snapshot is stale, expired, or below the required guarantee.
final class PluginRecoveryAuditSnapshotRejected implements Exception {
  final PluginRecoveryAuditSnapshotValidationReport validation;

  const PluginRecoveryAuditSnapshotRejected(this.validation);

  @override
  String toString() =>
      'Recovery audit snapshot rejected: ${validation.disposition.name}';
}

/// Generates a report only while its snapshot passes freshness validation both
/// before and after the existing reporter executes. This is a guard, not a lock.
final class PluginRecoverySnapshotBoundAuditReporter {
  final PluginRecoveryProvenanceAuditReporter reporter;
  final PluginRecoveryAuditSnapshotValidator validator;
  final DateTime Function() clock;
  final PluginRecoveryAuditSnapshotConsistency minimumConsistency;

  const PluginRecoverySnapshotBoundAuditReporter({
    required this.reporter,
    required this.validator,
    this.clock = DateTime.now,
    this.minimumConsistency =
        PluginRecoveryAuditSnapshotConsistency.sequentialWatermarks,
  });

  Future<PluginRecoveryBoundAuditReport> generate({
    required PluginRecoveryAuditSnapshot snapshot,
  }) async {
    if (reporter.chainId != snapshot.chainId) {
      throw ArgumentError('Reporter chain ID must match the supplied snapshot.');
    }

    final before = await validator.validate(
      snapshot: snapshot,
      now: clock(),
      minimumConsistency: minimumConsistency,
    );
    if (!before.isValid) throw PluginRecoveryAuditSnapshotRejected(before);

    final report = await reporter.generate(generatedAt: clock());
    final after = await validator.validate(
      snapshot: snapshot,
      now: clock(),
      minimumConsistency: minimumConsistency,
    );
    if (!after.isValid) throw PluginRecoveryAuditSnapshotRejected(after);

    return PluginRecoveryBoundAuditReport(snapshot: snapshot, report: report);
  }
}

/// Versioned JSON envelope that binds the existing report payload to its
/// snapshot identity and consistency metadata.
final class PluginRecoveryBoundAuditReportCodec {
  const PluginRecoveryBoundAuditReportCodec();

  String encode(PluginRecoveryBoundAuditReport bound) {
    final snapshot = bound.snapshot;
    return jsonEncode({
      'schemaVersion': 1,
      'snapshot': {
        'schemaVersion': snapshot.schemaVersion,
        'snapshotId': snapshot.snapshotId,
        'chainId': snapshot.chainId,
        'capturedAt': snapshot.capturedAt.toIso8601String(),
        'expiresAt': snapshot.expiresAt.toIso8601String(),
        'consistency': snapshot.consistency.name,
        'provenance': {
          'sequence': snapshot.provenanceSequence,
          'headDigestAlgorithm': snapshot.provenanceHeadDigestAlgorithm,
          'headDigest': snapshot.provenanceHeadDigest,
        },
        'anchors': {
          'sequence': snapshot.anchorSequence,
          'anchoredProvenanceSequence': snapshot.anchoredProvenanceSequence,
          'headDigestAlgorithm': snapshot.anchorHeadDigestAlgorithm,
          'headDigest': snapshot.anchorHeadDigest,
        },
        'keyHistory': {
          'sequence': snapshot.keyHistorySequence,
          'headEventId': snapshot.keyHistoryHeadEventId,
          'headKeyId': snapshot.keyHistoryHeadKeyId,
          'headAction': snapshot.keyHistoryHeadAction,
        },
      },
      'report': jsonDecode(
        const PluginRecoveryProvenanceAuditReportCodec().encode(bound.report),
      ),
    });
  }
}
