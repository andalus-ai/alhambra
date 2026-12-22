import 'dart:async';
import 'dart:io';

import 'package:test/test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:ky_accounting/accounting/accounting_core/models/exact_ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/accounting_posting_transaction.dart';
import 'package:ky_accounting/ky_accounting.dart';
import 'package:ky_accounting_sqlite/ky_accounting_sqlite.dart';
import 'package:ky_money/ky_money.dart';

void main() {
  group('SqliteExactAccountingPostingUnitOfWork', () {
    late sqlite.Database db;
    late SqliteExactAccountingPostingUnitOfWork uow;

    setUp(() {
      db = sqlite.sqlite3.openInMemory();
      uow = SqliteExactAccountingPostingUnitOfWork.fromDatabase(db);
    });
    tearDown(() async {
      await uow.close();
      db.dispose();
    });

    test('does not close the database while a transaction is active', () async {
      final entered = Completer<void>();
      final release = Completer<void>();
      final outer = uow.runExactInTransaction((tx) async {
        entered.complete();
        await release.future;
      });
      await entered.future;
      await expectLater(uow.close(), throwsA(isA<StateError>()));
      release.complete();
      await outer;
      await uow.runExactInTransaction((tx) async {});
    });

    test('rejects nested transactions without rolling back the active transaction', () async {
      final source = _source();
      final posting = _posting();
      await uow.runExactInTransaction((tx) async {
        await tx.insertExactPosting(source, posting);
        await expectLater(
          uow.runExactInTransaction((nested) async => nested.findExactPostingBySource(source)),
          throwsA(isA<StateError>()),
        );
        await tx.insertExactIdempotencyRecord(_record(source, posting));
      });
      final recovered = await uow.runExactInTransaction(
        (tx) => tx.findExactPostingBySource(source),
      );
      expect(recovered?.id, posting.id);
    });

    test('invalidates transaction handles after commit and rollback', () async {
      late ExactAccountingPostingTransaction escaped;
      await uow.runExactInTransaction((tx) async {
        escaped = tx;
      });
      await expectLater(
        escaped.findExactIdempotencyRecord(_source()),
        throwsA(isA<StateError>()),
      );

      late ExactAccountingPostingTransaction rolledBack;
      await expectLater(
        uow.runExactInTransaction((tx) async {
          rolledBack = tx;
          throw StateError('force rollback');
        }),
        throwsA(isA<StateError>()),
      );
      await expectLater(
        rolledBack.findExactPostingBySource(_source()),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects overlapping transaction attempts while callback is suspended', () async {
      final entered = Completer<void>();
      final release = Completer<void>();
      final outer = uow.runExactInTransaction((tx) async {
        entered.complete();
        await release.future;
      });
      await entered.future;
      await expectLater(
        uow.runExactInTransaction((tx) async {}),
        throwsA(isA<StateError>()),
      );
      release.complete();
      await outer;
    });

    test('commits exact posting, idempotency, audit and outbox atomically', () async {
      final source = _source();
      final posting = _posting();
      await uow.runExactInTransaction((tx) async {
        await tx.insertExactPosting(source, posting);
        await tx.insertExactIdempotencyRecord(_record(source, posting));
        await tx.appendExactAuditRecord(_audit(source, posting));
        await tx.appendExactOutboxMessage(_outbox(posting.id));
      });
      final replay = await uow.runExactInTransaction((tx) async {
        final record = await tx.findExactIdempotencyRecord(source);
        expect(record?.contentFingerprint, posting.contentFingerprint);
        return tx.findExactPostingBySource(source);
      });
      expect(replay?.toJson(), posting.toJson());
      expect((await uow.readExactOutbox(tenantId: 'tenant-a', companyId: 'company-a')).length, 1);
    });

    test('rolls back posting and all companion records after later failure', () async {
      final source = _source();
      final posting = _posting();
      await expectLater(uow.runExactInTransaction((tx) async {
        await tx.insertExactPosting(source, posting);
        await tx.insertExactIdempotencyRecord(_record(source, posting));
        await tx.appendExactAuditRecord(_audit(source, posting));
        await tx.appendExactOutboxMessage(_outbox(posting.id));
        await tx.appendExactOutboxMessage(_outbox(posting.id));
      }), throwsA(isA<Exception>()));
      for (final table in [
        'exact_accounting_postings', 'exact_accounting_posting_idempotency',
        'exact_accounting_posting_audit', 'exact_accounting_posting_outbox',
      ]) {
        expect(db.select('SELECT COUNT(*) AS c FROM $table').single['c'], 0);
      }
    });

    test('database rejects duplicate full source identity', () async {
      final source = _source();
      final first = _posting(id: 'exact-1');
      final second = _posting(id: 'exact-2');
      await uow.runExactInTransaction((tx) async {
        await tx.insertExactPosting(source, first);
        await tx.insertExactIdempotencyRecord(_record(source, first));
      });
      await expectLater(uow.runExactInTransaction((tx) async {
        await tx.insertExactPosting(source, second);
        await tx.insertExactIdempotencyRecord(_record(source, second));
      }), throwsA(isA<Exception>()));
      expect(db.select('SELECT COUNT(*) AS c FROM exact_accounting_postings').single['c'], 1);
    });

    test('tenant and company are part of every replay lookup', () async {
      final source = _source();
      final posting = _posting();
      await uow.runExactInTransaction((tx) async {
        await tx.insertExactPosting(source, posting);
        await tx.insertExactIdempotencyRecord(_record(source, posting));
      });
      final otherTenant = PostingSourceIdentity(
        tenantId: 'tenant-b', companyId: 'company-a', sourceSystem: 'billing',
        sourceType: 'invoice', sourceId: 'invoice-1', eventVersion: 1,
      );
      final otherCompany = PostingSourceIdentity(
        tenantId: 'tenant-a', companyId: 'company-b', sourceSystem: 'billing',
        sourceType: 'invoice', sourceId: 'invoice-1', eventVersion: 1,
      );
      final results = await uow.runExactInTransaction((tx) async => [
        await tx.findExactPostingBySource(otherTenant),
        await tx.findExactPostingBySource(otherCompany),
      ]);
      expect(results, [null, null]);
      expect(await uow.readExactOutbox(tenantId: 'tenant-b', companyId: 'company-a'), isEmpty);
    });

    test('preserves legacy tables and data during exact schema installation', () async {
      db.execute('CREATE TABLE accounting_postings (posting_id TEXT PRIMARY KEY, posting_json TEXT NOT NULL, inserted_at_micros INTEGER NOT NULL)');
      db.execute("INSERT INTO accounting_postings VALUES ('legacy-1', '{\"legacy\":true}', 1)");
      final reopened = SqliteExactAccountingPostingUnitOfWork.fromDatabase(db);
      try {
        expect(db.select('SELECT posting_json FROM accounting_postings').single['posting_json'], '{"legacy":true}');
        expect(db.select('PRAGMA user_version').single['user_version'], 0);
      } finally {
        await reopened.close();
      }
    });

    test('persists exact Money across close and reopen', () async {
      final directory = await Directory.systemTemp.createTemp('exact-ledger-');
      final path = '${directory.path}/ledger.sqlite';
      final durable = SqliteExactAccountingPostingUnitOfWork.open(path);
      final source = _source();
      final posting = _posting();
      await durable.runExactInTransaction((tx) async {
        await tx.insertExactPosting(source, posting);
        await tx.insertExactIdempotencyRecord(_record(source, posting));
        await tx.appendExactAuditRecord(_audit(source, posting));
        await tx.appendExactOutboxMessage(_outbox(posting.id));
      });
      await durable.close();
      final reopened = SqliteExactAccountingPostingUnitOfWork.open(path);
      try {
        final recovered = await reopened.runExactInTransaction((tx) => tx.findExactPostingBySource(source));
        expect(recovered?.lines.first.amount.toJson(), posting.lines.first.amount.toJson());
        expect((await reopened.readExactOutbox(tenantId: 'tenant-a', companyId: 'company-a')).single['event_id'], 'exact-event-1');
      } finally {
        await reopened.close();
        await directory.delete(recursive: true);
      }
    });
  });
}

PostingSourceIdentity _source() => PostingSourceIdentity(
  tenantId: 'tenant-a', companyId: 'company-a', sourceSystem: 'billing',
  sourceType: 'invoice', sourceId: 'invoice-1', eventVersion: 1,
);

ExactLedgerPosting _posting({String id = 'exact-posting-1'}) {
  final idr = CurrencyCode('IDR');
  final amount = Money.parse(currency: idr, value: '12345678901234567890.01');
  return ExactLedgerPosting(
    id: id, journalId: 'journal-exact-1', entryDate: DateTime.utc(2026, 12, 1),
    postedAt: DateTime.utc(2026, 12, 1, 10), reference: 'INV-EXACT-1',
    description: 'Exact SQLite posting', source: JournalSource.receivableInvoice,
    lines: [
      ExactLedgerPostingLine(id: 'line-debit', accountId: 'cash', accountName: 'Cash',
        side: JournalSide.debit, amount: amount),
      ExactLedgerPostingLine(id: 'line-credit', accountId: 'revenue', accountName: 'Revenue',
        side: JournalSide.credit, amount: amount),
    ],
  );
}

PostingIdempotencyRecord _record(PostingSourceIdentity source, ExactLedgerPosting posting) =>
    PostingIdempotencyRecord(source: source, contentFingerprint: posting.contentFingerprint,
      postingId: posting.id, recordedAt: DateTime.utc(2026, 12, 1, 10));

AccountingPostingAuditRecord _audit(PostingSourceIdentity source, ExactLedgerPosting posting) =>
    AccountingPostingAuditRecord(id: 'exact-audit-1', source: source, postingId: posting.id,
      actorId: 'system', action: 'accounting.exact_posting.created',
      occurredAt: DateTime.utc(2026, 12, 1, 10));

AccountingPostingOutboxMessage _outbox(String postingId) =>
    AccountingPostingOutboxMessage(eventId: 'exact-event-1', aggregateId: postingId,
      eventType: 'accounting.exact_posting.created',
      occurredAt: DateTime.utc(2026, 12, 1, 10),
      payloadJson: '{"postingId":"$postingId"}');
