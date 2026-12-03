import 'dart:io';

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:sqlite3/sqlite3.dart' as sq;

/// SQLite-specific operational inspection and passive WAL checkpoint adapter.
///
/// This adapter owns a separate connection to the same database used by
/// [SqlitePluginInstallJournal]. It never prunes audit records, mutates
/// installation projections, or runs VACUUM. Close it during host shutdown.
final class SqlitePluginInstallAuditOperations
    implements
        PluginInstallAuditStorageHealthProvider,
        PluginInstallAuditStorageMaintenanceProvider {
  final String _path;
  final sq.Database _db;
  bool _closed = false;

  SqlitePluginInstallAuditOperations(String path)
      : _path = path,
        _db = sq.sqlite3.open(path) {
    _db.execute('PRAGMA busy_timeout = 5000');
  }

  void close() {
    if (_closed) return;
    _db.dispose();
    _closed = true;
  }

  void _assertOpen() {
    if (_closed) {
      throw StateError('SQLite installation audit operations adapter is closed.');
    }
  }

  int? _fileBytes(String path) {
    if (path == ':memory:') return null;
    final file = File(path);
    return file.existsSync() ? file.lengthSync() : null;
  }

  String? _journalMode() {
    final rows = _db.select('PRAGMA journal_mode');
    return rows.isEmpty ? null : rows.first.values.first?.toString();
  }

  int _count(String table) =>
      _db.select('SELECT COUNT(*) AS count FROM $table').first['count'] as int;

  @override
  Future<PluginInstallAuditStorageHealth> inspectHealth() async {
    _assertOpen();
    final checkedAt = DateTime.now().toUtc();
    try {
      final schemaVersion =
          _db.select('PRAGMA user_version').first['user_version'] as int;
      final journalMode = _journalMode();
      final operationCount = _count('plugin_install_operation');
      final eventCount = _count('plugin_install_event');
      final unresolvedCount = _db.select("""
        SELECT COUNT(*) AS count
        FROM plugin_install_operation
        WHERE status NOT IN (
          'committed', 'rolledBack', 'failed', 'manuallyReconciled'
        )
      """).first['count'] as int;
      final archiveCount =
          schemaVersion >= 5 ? _count('plugin_install_audit_archive') : null;
      final restoredCount =
          schemaVersion >= 6 ? _count('plugin_install_audit_restore') : null;
      final walBytes = _fileBytes('$_path-wal');
      final warnings = <String>[];
      if (schemaVersion < 5) {
        warnings.add('Journal schema is older than v5; archive catalog metadata is unavailable.');
      } else if (schemaVersion < 6) {
        warnings.add('Journal schema is older than v6; archive restoration metadata is unavailable.');
      }
      if (journalMode?.toLowerCase() != 'wal' && _path != ':memory:') {
        warnings.add('File-backed journal is not using WAL mode.');
      }
      final state = warnings.isEmpty
          ? PluginInstallAuditStorageHealthState.healthy
          : PluginInstallAuditStorageHealthState.degraded;
      return PluginInstallAuditStorageHealth(
        state: state,
        checkedAt: checkedAt,
        schemaVersion: schemaVersion,
        journalMode: journalMode,
        operationCount: operationCount,
        eventCount: eventCount,
        unresolvedOperationCount: unresolvedCount,
        archiveCount: archiveCount,
        restoredArchiveCount: restoredCount,
        databaseBytes: _fileBytes(_path),
        walBytes: walBytes,
        warnings: warnings,
      );
    } catch (error) {
      return PluginInstallAuditStorageHealth(
        state: PluginInstallAuditStorageHealthState.unavailable,
        checkedAt: checkedAt,
        lastError: error.toString(),
        warnings: const [
          'Could not inspect the complete installation-audit schema.',
        ],
      );
    }
  }

  @override
  Future<PluginInstallAuditStorageMaintenanceResult> maintainStorage(
    PluginInstallAuditStorageMaintenanceRequest request,
  ) async {
    _assertOpen();
    final startedAt = DateTime.now().toUtc();
    final warnings = <String>[];
    int? walFrames;
    int? checkpointedFrames;
    bool? checkpointCompleted;

    if (request.checkpointWal) {
      if (_path == ':memory:' || _journalMode()?.toLowerCase() != 'wal') {
        warnings.add(
          'Passive WAL checkpoint is unavailable because this database is not file-backed in WAL mode.',
        );
      } else {
        final rows = _db.select('PRAGMA wal_checkpoint(PASSIVE)');
        if (rows.isNotEmpty) {
          final row = rows.first;
          final busy = row['busy'] as int;
          walFrames = row['log'] as int;
          checkpointedFrames = row['checkpointed'] as int;
          checkpointCompleted = busy == 0 && checkpointedFrames >= walFrames;
          if (checkpointCompleted != true) {
            warnings.add(
              'Passive checkpoint was incomplete; active readers or writers may still hold WAL frames.',
            );
          }
        } else {
          warnings.add('SQLite did not return passive checkpoint status.');
          checkpointCompleted = false;
        }
      }
    }

    return PluginInstallAuditStorageMaintenanceResult(
      startedAt: startedAt,
      completedAt: DateTime.now().toUtc(),
      checkpointRequested: request.checkpointWal,
      checkpointCompleted: checkpointCompleted,
      walFrames: walFrames,
      checkpointedFrames: checkpointedFrames,
      databaseBytes: _fileBytes(_path),
      walBytes: _fileBytes('$_path-wal'),
      warnings: warnings,
    );
  }
}
