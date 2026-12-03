/// Operational inspection and maintenance contracts for installation audit storage.
///
/// These optional capabilities remain separate from the core journal contract so
/// third-party journal adapters are not forced to implement SQLite-specific work.
enum PluginInstallAuditStorageHealthState {
  healthy,
  degraded,
  unavailable,
  unknown,
}

/// Read-only health snapshot. Null measurements mean unsupported, not zero.
final class PluginInstallAuditStorageHealth {
  final PluginInstallAuditStorageHealthState state;
  final DateTime checkedAt;
  final int? schemaVersion;
  final String? journalMode;
  final int? operationCount;
  final int? eventCount;
  final int? unresolvedOperationCount;
  final int? archiveCount;
  final int? restoredArchiveCount;
  final int? databaseBytes;
  final int? walBytes;
  final String? lastError;
  final List<String> warnings;

  PluginInstallAuditStorageHealth({
    required this.state,
    required this.checkedAt,
    this.schemaVersion,
    this.journalMode,
    this.operationCount,
    this.eventCount,
    this.unresolvedOperationCount,
    this.archiveCount,
    this.restoredArchiveCount,
    this.databaseBytes,
    this.walBytes,
    this.lastError,
    List<String> warnings = const [],
  }) : warnings = List.unmodifiable(warnings) {
    for (final value in [
      schemaVersion,
      operationCount,
      eventCount,
      unresolvedOperationCount,
      archiveCount,
      restoredArchiveCount,
      databaseBytes,
      walBytes,
    ]) {
      if (value != null && value < 0) {
        throw ArgumentError('Health measurements must not be negative.');
      }
    }
  }
}

/// Explicit maintenance request. This API intentionally exposes only a
/// non-blocking/passive WAL checkpoint; VACUUM and destructive compaction
/// remain host-managed maintenance-window operations.
final class PluginInstallAuditStorageMaintenanceRequest {
  final bool checkpointWal;

  const PluginInstallAuditStorageMaintenanceRequest({
    required this.checkpointWal,
  }) : assert(checkpointWal);
}

/// Result of a bounded, explicit storage-maintenance operation.
final class PluginInstallAuditStorageMaintenanceResult {
  final DateTime startedAt;
  final DateTime completedAt;
  final bool checkpointRequested;
  final bool? checkpointCompleted;
  final int? walFrames;
  final int? checkpointedFrames;
  final int? databaseBytes;
  final int? walBytes;
  final List<String> warnings;

  PluginInstallAuditStorageMaintenanceResult({
    required this.startedAt,
    required this.completedAt,
    required this.checkpointRequested,
    this.checkpointCompleted,
    this.walFrames,
    this.checkpointedFrames,
    this.databaseBytes,
    this.walBytes,
    List<String> warnings = const [],
  }) : warnings = List.unmodifiable(warnings) {
    if (completedAt.isBefore(startedAt)) {
      throw ArgumentError('completedAt must not be before startedAt.');
    }
    for (final value in [walFrames, checkpointedFrames, databaseBytes, walBytes]) {
      if (value != null && value < 0) {
        throw ArgumentError('Maintenance measurements must not be negative.');
      }
    }
  }

  bool get partial => warnings.isNotEmpty ||
      (checkpointRequested && checkpointCompleted != true);
}

/// Optional capability for inspecting installation-audit persistence health.
abstract interface class PluginInstallAuditStorageHealthProvider {
  Future<PluginInstallAuditStorageHealth> inspectHealth();
}

/// Optional capability for explicit installation-audit storage maintenance.
abstract interface class PluginInstallAuditStorageMaintenanceProvider {
  Future<PluginInstallAuditStorageMaintenanceResult> maintainStorage(
    PluginInstallAuditStorageMaintenanceRequest request,
  );
}
