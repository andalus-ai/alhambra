import 'project_snapshot_store.dart';

/// Read-only access to the legacy, unscoped snapshot during migration.
///
/// Implement this in the host using the same legacy storage backend and key
/// configuration that wrote the existing data. This port deliberately has no
/// delete operation: migration never destroys the source.
abstract interface class ProjectLegacySnapshotSource {
  Future<Map<String, Object?>?> readLegacy(String key);
}

enum ProjectSnapshotMigrationStatus {
  sourceMissing,
  copiedAndVerified,
  alreadyPresent,
  targetConflict,
}

/// Result of a non-destructive, single-key snapshot migration.
final class ProjectSnapshotMigrationResult {
  const ProjectSnapshotMigrationResult({
    required this.key,
    required this.status,
  });

  final String key;
  final ProjectSnapshotMigrationStatus status;
}

/// Copies one legacy snapshot into a scoped target and verifies read-back.
///
/// Retry behavior:
/// - Missing source is a no-op.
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
    final legacy = await source.readLegacy(key);
    if (legacy == null) {
      return ProjectSnapshotMigrationResult(
        key: key,
        status: ProjectSnapshotMigrationStatus.sourceMissing,
      );
    }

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
