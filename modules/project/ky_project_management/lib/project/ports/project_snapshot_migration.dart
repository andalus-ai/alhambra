import 'project_snapshot_store.dart';

/// Read-only access to the legacy, unscoped snapshot during migration.
///
/// Implement this in the host using the verified legacy backend and key
/// configuration. A missing value must mean the key was checked successfully
/// and is genuinely absent; decoding, access, ownership and backend failures
/// must be represented as [ProjectLegacySnapshotRejected].
///
/// This port deliberately has no delete operation: migration never destroys
/// the source.
abstract interface class ProjectLegacySnapshotSource {
  Future<ProjectLegacySnapshotReadResult> readLegacy(String key);
}

/// The only non-error result that permits migration to continue.
sealed class ProjectLegacySnapshotReadResult {
  const ProjectLegacySnapshotReadResult();
}

/// The source was read successfully and the requested key does not exist.
final class ProjectLegacySnapshotMissing
    extends ProjectLegacySnapshotReadResult {
  const ProjectLegacySnapshotMissing();
}

/// A present legacy snapshot was successfully accessed, decoded and validated.
///
/// The host adapter must not construct this result until it has completed its
/// required source-access and ownership checks.
final class ProjectLegacySnapshotAvailable
    extends ProjectLegacySnapshotReadResult {
  ProjectLegacySnapshotAvailable(Map<String, Object?> snapshot)
    : snapshot = Map<String, Object?>.unmodifiable(snapshot);

  final Map<String, Object?> snapshot;
}

/// A source read that cannot safely be treated as missing or migrated.
final class ProjectLegacySnapshotRejected
    extends ProjectLegacySnapshotReadResult {
  const ProjectLegacySnapshotRejected({
    required this.failure,
    this.diagnosticCode,
  });

  final ProjectLegacySnapshotReadFailure failure;

  /// Optional non-sensitive, machine-readable code. Never put snapshot data,
  /// credentials, encryption material or raw exception text here.
  final String? diagnosticCode;
}

/// Reasons a legacy source adapter must stop migration.
enum ProjectLegacySnapshotReadFailure {
  corruptData,
  unsupportedSchema,
  decryptionFailed,
  accessDenied,
  ownershipUnverified,
  sourceUnavailable,
}

enum ProjectSnapshotMigrationStatus {
  sourceMissing,
  sourceRejected,
  copiedAndVerified,
  alreadyPresent,
  targetConflict,
}

/// Result of a non-destructive, single-key snapshot migration.
final class ProjectSnapshotMigrationResult {
  const ProjectSnapshotMigrationResult({
    required this.key,
    required this.status,
    this.sourceFailure,
    this.diagnosticCode,
  });

  final String key;
  final ProjectSnapshotMigrationStatus status;
  final ProjectLegacySnapshotReadFailure? sourceFailure;
  final String? diagnosticCode;
}

/// Copies one validated legacy snapshot into a scoped target and verifies
/// read-back.
///
/// Retry behavior:
/// - Confirmed missing source is a no-op.
/// - Rejected source is reported without touching the target.
/// - An identical existing target is treated as already migrated.
/// - A different existing target is never overwritten.
/// - A failed write/read-back throws; the source is never deleted.
///
/// The caller must serialize migration for a given target scope/key and must
/// authorize the legacy read and scoped target operations in the host.
final class ProjectSnapshotMigrator {
  const ProjectSnapshotMigrator({
    required this.source,
    required this.target,
    required this.key,
  });

  final ProjectLegacySnapshotSource source;
  final ProjectSnapshotStore target;
  final String key;

  Future<ProjectSnapshotMigrationResult> migrate() async {
    final sourceResult = await source.readLegacy(key);
    if (sourceResult is ProjectLegacySnapshotMissing) {
      return ProjectSnapshotMigrationResult(
        key: key,
        status: ProjectSnapshotMigrationStatus.sourceMissing,
      );
    }
    if (sourceResult is ProjectLegacySnapshotRejected) {
      return ProjectSnapshotMigrationResult(
        key: key,
        status: ProjectSnapshotMigrationStatus.sourceRejected,
        sourceFailure: sourceResult.failure,
        diagnosticCode: sourceResult.diagnosticCode,
      );
    }

    final legacy =
        (sourceResult as ProjectLegacySnapshotAvailable).snapshot;
    final existing = await target.read();
    if (existing != null) {
      return ProjectSnapshotMigrationResult(
        key: key,
        status:
            _jsonValueEquals(existing, legacy)
                ? ProjectSnapshotMigrationStatus.alreadyPresent
                : ProjectSnapshotMigrationStatus.targetConflict,
      );
    }

    await target.write(legacy);
    final verified = await target.read();
    if (verified == null || !_jsonValueEquals(verified, legacy)) {
      throw StateError(
        'Project snapshot migration read-back verification failed for "$key". '
        'The legacy source has been preserved; inspect the target before retrying.',
      );
    }

    return ProjectSnapshotMigrationResult(
      key: key,
      status: ProjectSnapshotMigrationStatus.copiedAndVerified,
    );
  }
}

bool _jsonValueEquals(Object? left, Object? right) {
  if (left is num && right is num) return left == right;
  if (left is List && right is List) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (!_jsonValueEquals(left[index], right[index])) return false;
    }
    return true;
  }
  if (left is Map && right is Map) {
    if (left.length != right.length) return false;
    for (final entry in left.entries) {
      if (!right.containsKey(entry.key) ||
          !_jsonValueEquals(entry.value, right[entry.key])) {
        return false;
      }
    }
    return true;
  }
  return left == right;
}
