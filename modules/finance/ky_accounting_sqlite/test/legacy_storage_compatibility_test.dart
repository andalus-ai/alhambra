import 'dart:convert';
import 'dart:io';

import 'package:ky_accounting/accounting/accounting_core/models/ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/accounting_posting_transaction.dart';
import 'package:ky_accounting_sqlite/ky_accounting_sqlite.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:test/test.dart';

const fixture =
    '{"id":"legacy-posting-1","journalId":"journal-legacy-1",'
    '"entryDate":"2026-12-01T00:00:00.000Z",'
    '"postedAt":"2026-12-01T10:00:00.000Z",'
    '"reference":"INV-LEGACY-1","description":"Legacy fixture posting",'
    '"source":"receivableInvoice","lines":['
    '{"id":"line-debit","accountId":"cash","accountName":"Cash",'
    '"side":"debit","amount":100.0,"memo":null},'
    '{"id":"line-credit","accountId":"revenue","accountName":"Revenue",'
    '"side":"credit","amount":100.0,"memo":null}]}';

void main() {
  group('legacy SQLite compatibility fixtures', () {
    test('legacy posting JSON fixture round-trips without shape changes', () {
      final posting =
          LedgerPosting.fromJson(jsonDecode(fixture) as Map<String, dynamic>);
      expect(jsonEncode(posting.toJson()), fixture);
    });

    test('legacy schema v1 columns and version remain stable', () async {
      final db = sqlite.sqlite3.openInMemory();
      final uow = SqliteAccountingPostingUnitOfWork.fromDatabase(db);
      try {
        expect(db.select('PRAGMA user_version').single['user_version'], 1);
        expect(_columns(db, 'accounting_postings'), [
          'posting_id',
          'posting_json',
          'inserted_at_micros',
        ]);
        expect(_columns(db, 'accounting_posting_idempotency'), [
          'tenant_id',
          'company_id',
          'source_system',
          'source_type',
          'source_id',
          'event_version',
          'content_fingerprint',
          'posting_id',
          'recorded_at_micros',
        ]);
        expect(_columns(db, 'accounting_posting_audit'), [
          'audit_id',
          'tenant_id',
          'company_id',
          'source_system',
          'source_type',
          'source_id',
          'event_version',
          'posting_id',
          'actor_id',
          'action',
          'occurred_at_micros',
          'details_json',
        ]);
        expect(_columns(db, 'accounting_posting_outbox'), [
          'event_id',
          'aggregate_id',
          'event_type',
          'occurred_at_micros',
          'payload_json',
        ]);
      } finally {
        await uow.close();
        db.dispose();
      }
    });

    test('pre-existing v1 posting payload survives close and reopen byte-for-byte',
        () async {
      final directory =
          await Directory.systemTemp.createTemp('legacy-accounting-fixture-');
      final path = '${directory.path}/legacy.sqlite';
      final db = sqlite.sqlite3.open(path);
      final initial = SqliteAccountingPostingUnitOfWork.fromDatabase(db);
      try {
        db.execute(
          'INSERT INTO accounting_postings'
          '(posting_id, posting_json, inserted_at_micros) VALUES (?, ?, ?)',
          ['legacy-posting-1', fixture, 1796128800000000],
        );
        db.execute(
          'INSERT INTO accounting_posting_idempotency('
          'tenant_id, company_id, source_system, source_type, source_id, '
          'event_version, content_fingerprint, posting_id, recorded_at_micros) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'tenant-1',
            'company-1',
            'billing',
            'invoice',
            'invoice-1',
            1,
            'sha256:legacy-fixture',
            'legacy-posting-1',
            1796128800000000,
          ],
        );
      } finally {
        await initial.close();
        db.dispose();
      }

      final reopened = SqliteAccountingPostingUnitOfWork.open(path);
      try {
        final posting = await reopened.runInTransaction(
          (tx) => tx.findPostingBySource(_source()),
        );
        expect(posting?.id, 'legacy-posting-1');
        expect(jsonEncode(posting?.toJson()), fixture);
        expect(await reopened.readOutbox(), isEmpty);
      } finally {
        await reopened.close();
        await directory.delete(recursive: true);
      }
    });
  });
}

List<String> _columns(sqlite.Database db, String table) => db
    .select('PRAGMA table_info($table)')
    .map((row) => row['name'] as String)
    .toList(growable: false);

PostingSourceIdentity _source() => PostingSourceIdentity(
      tenantId: 'tenant-1',
      companyId: 'company-1',
      sourceSystem: 'billing',
      sourceType: 'invoice',
      sourceId: 'invoice-1',
      eventVersion: 1,
    );
