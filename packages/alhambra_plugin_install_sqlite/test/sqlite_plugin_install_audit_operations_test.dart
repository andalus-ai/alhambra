import 'dart:io';

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_install_sqlite/alhambra_plugin_install_sqlite.dart';
import 'package:test/test.dart';

void main() {
  group('SQLite installation audit operations', () {
    test('reports journal, audit, archive and WAL health', () async {
      final directory =
          await Directory.systemTemp.createTemp('alhambra-audit-ops-');
      final path = '${directory.path}/journal.sqlite';
      final journal = SqlitePluginInstallJournal(path);
      final operations = SqlitePluginInstallAuditOperations(path);
      addTearDown(() async {
        operations.close();
        journal.close();
        await directory.delete(recursive: true);
      });

      await journal.write(PluginInstallJournalEntry(
        operationId: 'ops-committed',
        pluginId: 'example.ops',
        version: '1.0.0',
        status: PluginInstallJournalStatus.committed,
        updatedAt: DateTime.utc(2026, 12, 1),
      ));
      await journal.write(PluginInstallJournalEntry(
        operationId: 'ops-pending',
        pluginId: 'example.pending',
        version: '1.0.0',
        status: PluginInstallJournalStatus.stagingCreated,
        updatedAt: DateTime.utc(2026, 12, 2),
      ));

      final health = await operations.inspectHealth();
      expect(health.state, PluginInstallAuditStorageHealthState.healthy);
      expect(health.schemaVersion, 6);
      expect(health.journalMode?.toLowerCase(), 'wal');
      expect(health.operationCount, 2);
      expect(health.eventCount, 2);
      expect(health.unresolvedOperationCount, 1);
      expect(health.archiveCount, 0);
      expect(health.restoredArchiveCount, 0);
      expect(health.databaseBytes, isNotNull);
    });

    test('performs an explicit passive WAL checkpoint and reports outcome',
        () async {
      final directory =
          await Directory.systemTemp.createTemp('alhambra-audit-checkpoint-');
      final path = '${directory.path}/journal.sqlite';
      final journal = SqlitePluginInstallJournal(path);
      final operations = SqlitePluginInstallAuditOperations(path);
      addTearDown(() async {
        operations.close();
        journal.close();
        await directory.delete(recursive: true);
      });

      await journal.write(PluginInstallJournalEntry(
        operationId: 'checkpoint-op',
        pluginId: 'example.checkpoint',
        version: '1.0.0',
        status: PluginInstallJournalStatus.committed,
        updatedAt: DateTime.utc(2026, 12, 1),
      ));

      final result = await operations.maintainStorage(
        const PluginInstallAuditStorageMaintenanceRequest(
          checkpointWal: true,
        ),
      );
      expect(result.checkpointRequested, isTrue);
      expect(result.checkpointCompleted, isTrue);
      expect(result.walFrames, isNotNull);
      expect(result.checkpointedFrames, isNotNull);
      expect(result.completedAt.isBefore(result.startedAt), isFalse);
    });

    test('reports passive checkpoint as unsupported for in-memory stores',
        () async {
      final journal = SqlitePluginInstallJournal.memory();
      final operations = SqlitePluginInstallAuditOperations(':memory:');
      addTearDown(operations.close);
      addTearDown(journal.close);

      final result = await operations.maintainStorage(
        const PluginInstallAuditStorageMaintenanceRequest(
          checkpointWal: true,
        ),
      );
      expect(result.checkpointCompleted, isNull);
      expect(result.partial, isTrue);
      expect(result.warnings, isNotEmpty);
    });
  });
}
