import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_install_sqlite/alhambra_plugin_install_sqlite.dart';
import 'package:test/test.dart';

final class _Archive implements
    PluginInstallAuditArchiveStore,
    PluginInstallAuditArchiveReader {
  bool verificationResult = true;
  PluginInstallAuditArchiveDocument? document;

  @override
  Future<PluginInstallAuditArchiveReceipt> archiveAndVerify(
    PluginInstallAuditArchiveBatch batch,
  ) async {
    final receipt = PluginInstallAuditArchiveReceipt(
      archiveId: 'restore-${batch.batchId}',
      batchId: batch.batchId,
      digest: 'sha256:restore-test',
      recordCount: batch.records.length,
      eventIds: batch.records.map((record) => record.eventId).toList(),
      cutoff: batch.cutoff,
      archivedAt: batch.createdAt,
    );
    document = PluginInstallAuditArchiveDocument(
      batch: batch,
      receipt: receipt,
    );
    return receipt;
  }

  @override
  Future<bool> verify(PluginInstallAuditArchiveReceipt receipt) async =>
      verificationResult && receipt.digest == 'sha256:restore-test';

  @override
  Future<PluginInstallAuditArchiveDocument?> readArchive(
    PluginInstallAuditArchiveManifest manifest,
  ) async =>
      document?.receipt.archiveId == manifest.archiveId ? document : null;
}

void main() {
  group('SQLite installation audit archive restoration', () {
    test('restores a verified complete archive and preserves event identity',
        () async {
      final journal = SqlitePluginInstallJournal.memory();
      addTearDown(journal.close);
      final archive = _Archive();
      final started = DateTime.utc(2026, 10, 1);
      await journal.write(PluginInstallJournalEntry(
        operationId: 'restore-op',
        pluginId: 'example.restore',
        version: '1.0.0',
        status: PluginInstallJournalStatus.verificationStarted,
        updatedAt: started,
      ));
      await journal.write(PluginInstallJournalEntry(
        operationId: 'restore-op',
        pluginId: 'example.restore',
        version: '1.0.0',
        status: PluginInstallJournalStatus.committed,
        updatedAt: started.add(const Duration(minutes: 1)),
      ));

      final cutoff = DateTime.utc(2026, 11, 1);
      final original = await journal.previewPrunableAudit(before: cutoff);
      final batch = PluginInstallAuditArchiveBatch(
        batchId: 'restore-batch',
        createdAt: DateTime.utc(2026, 11, 28),
        cutoff: cutoff,
        records: original,
      );
      final receipt = await archive.archiveAndVerify(batch);
      await journal.pruneArchivedAudit(
        batch: batch,
        receipt: receipt,
        archiveStore: archive,
      );
      expect(await journal.queryAudit(const PluginInstallAuditQuery()), isEmpty);

      final manifest = (await journal.listAuditArchives()).single;
      final document = await archive.readArchive(manifest);
      expect(document, isNotNull);
      final restored = await journal.restoreArchivedAudit(
        manifest: manifest,
        batch: document!.batch,
        receipt: document.receipt,
        archiveStore: archive,
      );

      expect(restored, original.length);
      final after = await journal.queryAudit(const PluginInstallAuditQuery());
      expect(after.map((event) => event.eventId).toSet(),
          original.map((event) => event.eventId).toSet());
      expect(after.map((event) => event.revision).toSet(),
          original.map((event) => event.revision).toSet());
      expect(after.map((event) => event.status).toSet(),
          original.map((event) => event.status).toSet());
      expect(await journal.archivedEventIds(manifest.archiveId),
          original.map((event) => event.eventId).toList()..sort());
      expect(await journal.previewPrunableAudit(before: cutoff), isEmpty);

      await expectLater(
        journal.restoreArchivedAudit(
          manifest: manifest,
          batch: document.batch,
          receipt: document.receipt,
          archiveStore: archive,
        ),
        throwsStateError,
      );
    });

    test('restores manual reconciliation evidence with its event', () async {
      final journal = SqlitePluginInstallJournal.memory();
      addTearDown(journal.close);
      final archive = _Archive();
      final started = DateTime.utc(2026, 10, 1);
      await journal.write(PluginInstallJournalEntry(
        operationId: 'restore-manual-op',
        pluginId: 'example.manual.restore',
        version: '2.0.0',
        status: PluginInstallJournalStatus.needsReconciliation,
        updatedAt: started,
      ));
      await journal.reconcileManually(
        operationId: 'restore-manual-op',
        expectedUpdatedAt: started,
        resolution: PluginInstallManualResolution.absentAndClean,
        resolutionId: 'restore-resolution',
        operatorId: 'operator-restore',
        evidenceSummary: 'Incident INC-restore.',
        resolvedAt: started.add(const Duration(minutes: 1)),
      );

      final cutoff = DateTime.utc(2026, 11, 1);
      final original = await journal.previewPrunableAudit(before: cutoff);
      final batch = PluginInstallAuditArchiveBatch(
        batchId: 'restore-manual-batch',
        createdAt: DateTime.utc(2026, 11, 28),
        cutoff: cutoff,
        records: original,
      );
      final receipt = await archive.archiveAndVerify(batch);
      await journal.pruneArchivedAudit(
        batch: batch,
        receipt: receipt,
        archiveStore: archive,
      );
      expect(await journal.manualReconciliations('restore-manual-op'), isEmpty);

      final manifest = (await journal.listAuditArchives()).single;
      final document = (await archive.readArchive(manifest))!;
      await journal.restoreArchivedAudit(
        manifest: manifest,
        batch: document.batch,
        receipt: document.receipt,
        archiveStore: archive,
      );

      final evidence = await journal.manualReconciliations('restore-manual-op');
      expect(evidence, hasLength(1));
      expect(evidence.single.resolution,
          PluginInstallManualResolution.absentAndClean);
      expect(evidence.single.operatorId, 'operator-restore');
      expect(evidence.single.evidenceSummary, 'Incident INC-restore.');
      final audit = await journal.queryAudit(const PluginInstallAuditQuery(
        status: PluginInstallJournalStatus.manuallyReconciled,
      ));
      expect(audit, hasLength(1));
      expect(audit.single.evidenceSummary, 'Incident INC-restore.');
    });

    test('verification failure and incomplete payload never restore rows',
        () async {
      final journal = SqlitePluginInstallJournal.memory();
      addTearDown(journal.close);
      final archive = _Archive();
      final time = DateTime.utc(2026, 10, 1);
      await journal.write(PluginInstallJournalEntry(
        operationId: 'restore-failure-op',
        pluginId: 'example.restore.failure',
        version: '1.0.0',
        status: PluginInstallJournalStatus.committed,
        updatedAt: time,
      ));
      final cutoff = DateTime.utc(2026, 11, 1);
      final records = await journal.previewPrunableAudit(before: cutoff);
      final batch = PluginInstallAuditArchiveBatch(
        batchId: 'restore-failure-batch',
        createdAt: DateTime.utc(2026, 11, 28),
        cutoff: cutoff,
        records: records,
      );
      final receipt = await archive.archiveAndVerify(batch);
      await journal.pruneArchivedAudit(
        batch: batch,
        receipt: receipt,
        archiveStore: archive,
      );
      final manifest = (await journal.listAuditArchives()).single;
      final document = (await archive.readArchive(manifest))!;

      archive.verificationResult = false;
      await expectLater(
        journal.restoreArchivedAudit(
          manifest: manifest,
          batch: document.batch,
          receipt: document.receipt,
          archiveStore: archive,
        ),
        throwsStateError,
      );
      archive.verificationResult = true;
      final incomplete = PluginInstallAuditArchiveBatch(
        batchId: document.batch.batchId,
        createdAt: document.batch.createdAt,
        cutoff: document.batch.cutoff,
        records: const [],
      );
      await expectLater(
        journal.restoreArchivedAudit(
          manifest: manifest,
          batch: incomplete,
          receipt: document.receipt,
          archiveStore: archive,
        ),
        throwsArgumentError,
      );
      expect(await journal.queryAudit(const PluginInstallAuditQuery()), isEmpty);
      expect(await journal.findAuditArchive(manifest.archiveId), isNotNull);
    });
  });
}
