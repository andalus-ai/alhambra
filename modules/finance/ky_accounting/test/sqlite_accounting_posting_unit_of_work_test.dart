import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/adapters/sqlite_accounting_posting_unit_of_work.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/models/ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/accounting_posting_transaction.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  group('SqliteAccountingPostingUnitOfWork', () {
    late sqlite.Database database;
    late SqliteAccountingPostingUnitOfWork unitOfWork;

    setUp(() {
      database = sqlite.sqlite3.openInMemory();
      unitOfWork = SqliteAccountingPostingUnitOfWork.fromDatabase(database);
    });
    tearDown(() async {
      await unitOfWork.close();
      database.dispose();
    });

    test('commits posting, idempotency, audit and outbox atomically', () async {
      final source = _source();
      final posting = _posting();
      await unitOfWork.runInTransaction((tx) async {
        await tx.insertPosting(posting);
        await tx.insertIdempotencyRecord(_idempotency(source, posting.id));
        await tx.appendAuditRecord(_audit(source, posting.id));
        await tx.appendOutboxMessage(_outbox(posting.id));
      });
      final replay = await unitOfWork.runInTransaction((tx) => tx.findPostingBySource(source));
      expect(replay?.id, posting.id);
      expect((await unitOfWork.readOutbox()).length, 1);
      expect(database.select('SELECT COUNT(*) AS count FROM accounting_posting_audit').single['count'], 1);
    });

    test('rolls back every write when a later write fails', () async {
      final source = _source();
      final posting = _posting();
      await expectLater(unitOfWork.runInTransaction((tx) async {
        await tx.insertPosting(posting);
        await tx.insertIdempotencyRecord(_idempotency(source, posting.id));
        await tx.appendAuditRecord(_audit(source, posting.id));
        await tx.appendOutboxMessage(_outbox(posting.id));
        await tx.appendOutboxMessage(_outbox(posting.id));
      }), throwsA(isA<Exception>()));
      for (final table in [
        'accounting_postings', 'accounting_posting_idempotency',
        'accounting_posting_audit', 'accounting_posting_outbox',
      ]) {
        expect(database.select('SELECT COUNT(*) AS count FROM $table').single['count'], 0);
      }
    });

    test('database uniqueness rejects duplicate source identity', () async {
      final source = _source();
      final first = _posting(id: 'posting-1');
      final second = _posting(id: 'posting-2');
      await unitOfWork.runInTransaction((tx) async {
        await tx.insertPosting(first);
        await tx.insertIdempotencyRecord(_idempotency(source, first.id));
      });
      await expectLater(unitOfWork.runInTransaction((tx) async {
        await tx.insertPosting(second);
        await tx.insertIdempotencyRecord(_idempotency(source, second.id));
      }), throwsA(isA<Exception>()));
      expect(database.select('SELECT COUNT(*) AS count FROM accounting_postings').single['count'], 1);
    });

    test('recovers committed posting and outbox after reopening file database', () async {
      final directory = await Directory.systemTemp.createTemp('accounting-sqlite-');
      final path = '${directory.path}/ledger.sqlite';
      final durable = SqliteAccountingPostingUnitOfWork.open(path);
      final source = _source();
      final posting = _posting();
      await durable.runInTransaction((tx) async {
        await tx.insertPosting(posting);
        await tx.insertIdempotencyRecord(_idempotency(source, posting.id));
        await tx.appendAuditRecord(_audit(source, posting.id));
        await tx.appendOutboxMessage(_outbox(posting.id));
      });
      await durable.close();
      final reopened = SqliteAccountingPostingUnitOfWork.open(path);
      try {
        final recovered = await reopened.runInTransaction((tx) => tx.findPostingBySource(source));
        expect(recovered?.id, posting.id);
        expect((await reopened.readOutbox()).single['event_id'], 'event-1');
      } finally {
        await reopened.close();
        await directory.delete(recursive: true);
      }
    });
  });
}

PostingSourceIdentity _source() => PostingSourceIdentity(
  tenantId: 'tenant-1', companyId: 'company-1', sourceSystem: 'billing',
  sourceType: 'invoice', sourceId: 'invoice-1', eventVersion: 1,
);

LedgerPosting _posting({String id = 'posting-1'}) => LedgerPosting(
  id: id, journalId: 'journal-1', entryDate: DateTime.utc(2026, 12, 1),
  postedAt: DateTime.utc(2026, 12, 1, 10), reference: 'INV-1',
  description: 'Test posting', source: JournalSource.receivableInvoice,
  lines: const [
    LedgerPostingLine(id: 'line-1', accountId: 'cash', accountName: 'Cash',
      side: JournalSide.debit, amount: 100),
    LedgerPostingLine(id: 'line-2', accountId: 'revenue', accountName: 'Revenue',
      side: JournalSide.credit, amount: 100),
  ],
);

PostingIdempotencyRecord _idempotency(PostingSourceIdentity source, String postingId) =>
    PostingIdempotencyRecord(source: source, contentFingerprint: 'sha256:canonical-test',
      postingId: postingId, recordedAt: DateTime.utc(2026, 12, 1, 10));

AccountingPostingAuditRecord _audit(PostingSourceIdentity source, String postingId) =>
    AccountingPostingAuditRecord(id: 'audit-1', source: source, postingId: postingId,
      actorId: 'system', action: 'posting.created', occurredAt: DateTime.utc(2026, 12, 1, 10));

AccountingPostingOutboxMessage _outbox(String postingId) =>
    AccountingPostingOutboxMessage(eventId: 'event-1', aggregateId: postingId,
      eventType: 'accounting.posting.created', occurredAt: DateTime.utc(2026, 12, 1, 10),
      payloadJson: '{"postingId":"$postingId"}');
