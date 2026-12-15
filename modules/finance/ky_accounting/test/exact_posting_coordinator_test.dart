import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/exact_ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/models/ledger_posting.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/accounting_posting_transaction.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/exact_accounting_posting_transaction.dart';
import 'package:ky_accounting/accounting/accounting_core/services/exact_posting_coordinator.dart';
import 'package:ky_money/ky_money.dart';

void main() {
  group('DefaultExactPostingCoordinator', () {
    late _MemoryUnitOfWork uow;
    late _AllowAuthorization authorization;
    late _AllowContextValidator validator;
    late DefaultExactPostingCoordinator coordinator;

    setUp(() {
      uow = _MemoryUnitOfWork();
      authorization = _AllowAuthorization();
      validator = _AllowContextValidator();
      coordinator = DefaultExactPostingCoordinator(
        unitOfWork: uow,
        authorization: authorization,
        contextValidator: validator,
      );
    });

    test('commits exact posting and all companion records in one transaction', () async {
      final result = await coordinator.commit(_command());
      expect(result, isA<ExactPostingCommitted>());
      expect((result as ExactPostingCommitted).replayed, isFalse);
      expect(uow.committedWrites, ['posting', 'idempotency', 'audit', 'outbox']);
      expect(uow.transactionCount, 1);
      expect(validator.calls, 1);
    });

    test('same source and fingerprint returns original immutable posting', () async {
      final first = await coordinator.commit(_command());
      final retry = await coordinator.commit(_command(
        posting: _posting(id: 'new-generated-id', postedAt: DateTime.utc(2026, 12, 2)),
      ));
      expect(first, isA<ExactPostingCommitted>());
      expect(retry, isA<ExactPostingCommitted>());
      final replay = retry as ExactPostingCommitted;
      expect(replay.replayed, isTrue);
      expect(replay.posting.id, 'posting-1');
      expect(uow.committedWrites, ['posting', 'idempotency', 'audit', 'outbox']);
      expect(validator.calls, 1, reason: 'replay must not re-run mutable period/account validation');
    });

    test('changed payload under same source identity is rejected', () async {
      await coordinator.commit(_command());
      final result = await coordinator.commit(_command(
        posting: _posting(amount: '11.00'),
      ));
      expect(result, isA<ExactPostingRejected>());
      expect((result as ExactPostingRejected).rejection.code,
          ExactPostingFailureCode.idempotencyConflict);
      expect(uow.committedWrites.length, 4);
    });

    test('authorization runs before persisted records can be read', () async {
      authorization.failure = const ExactPostingRejection(
        ExactPostingFailureCode.unauthorized, 'Not authorized.',
      );
      final result = await coordinator.commit(_command());
      expect(result, isA<ExactPostingRejected>());
      expect(uow.transactionCount, 0);
    });

    test('account and period validation rejection rolls back all writes', () async {
      validator.failure = const ExactPostingRejection(
        ExactPostingFailureCode.validationFailed, 'Account or period is invalid.',
      );
      final result = await coordinator.commit(_command());
      expect(result, isA<ExactPostingRejected>());
      expect(uow.committedWrites, isEmpty);
      expect(uow.transactionCount, 1);
    });

    test('persistence failure is returned as a safe typed rejection', () async {
      uow.failOn = 'audit';
      final result = await coordinator.commit(_command());
      expect(result, isA<ExactPostingRejected>());
      expect((result as ExactPostingRejected).rejection.code,
          ExactPostingFailureCode.persistenceAborted);
      expect(uow.committedWrites, isEmpty);
    });

    test('invalid envelope never opens a transaction', () async {
      final result = await coordinator.commit(_command(actorId: ' '));
      expect(result, isA<ExactPostingRejected>());
      expect((result as ExactPostingRejected).rejection.code,
          ExactPostingFailureCode.invalidCommand);
      expect(uow.transactionCount, 0);
    });
  });
}

PostingSourceIdentity _source() => PostingSourceIdentity(
  tenantId: 'tenant-a',
  companyId: 'company-a',
  sourceSystem: 'billing',
  sourceType: 'invoice',
  sourceId: 'invoice-1',
  eventVersion: 1,
);

ExactLedgerPosting _posting({
  String id = 'posting-1',
  String amount = '10.00',
  DateTime? postedAt,
}) {
  final money = Money.parse(currency: CurrencyCode('IDR'), value: amount);
  return ExactLedgerPosting(
    id: id,
    journalId: 'journal-1',
    entryDate: DateTime.utc(2026, 12, 1),
    postedAt: postedAt ?? DateTime.utc(2026, 12, 1, 10),
    reference: 'INV-1',
    description: 'Invoice posting',
    source: JournalSource.receivableInvoice,
    lines: [
      ExactLedgerPostingLine(
        id: 'debit', accountId: 'cash', accountName: 'Cash',
        side: JournalSide.debit, amount: money,
      ),
      ExactLedgerPostingLine(
        id: 'credit', accountId: 'revenue', accountName: 'Revenue',
        side: JournalSide.credit, amount: money,
      ),
    ],
  );
}

ExactPostingCommand _command({
  ExactLedgerPosting? posting,
  String actorId = 'actor-a',
}) {
  final value = posting ?? _posting();
  return ExactPostingCommand(
    source: _source(),
    posting: value,
    actorId: actorId,
    auditId: 'audit-1',
    outboxEventId: 'event-1',
    outboxEventType: 'accounting.exact_posting.created',
    outboxPayloadJson: '{"postingId":"${value.id}"}',
  );
}

class _AllowAuthorization implements ExactPostingAuthorization {
  ExactPostingRejection? failure;
  @override
  Future<ExactPostingRejection?> authorize(ExactPostingCommand command) async => failure;
}

class _AllowContextValidator implements ExactPostingContextValidator {
  int calls = 0;
  ExactPostingRejection? failure;
  @override
  Future<ExactPostingRejection?> validate(
    ExactAccountingPostingTransaction transaction,
    ExactPostingCommand command,
  ) async {
    calls++;
    return failure;
  }
}

class _MemoryUnitOfWork implements ExactAccountingPostingUnitOfWork {
  final Map<PostingSourceIdentity, PostingIdempotencyRecord> records = {};
  final Map<PostingSourceIdentity, ExactLedgerPosting> postings = {};
  final List<String> committedWrites = [];
  int transactionCount = 0;
  String? failOn;

  @override
  Future<T> runExactInTransaction<T>(
    Future<T> Function(ExactAccountingPostingTransaction transaction) action,
  ) async {
    transactionCount++;
    final pending = <String>[];
    final stagedRecords = Map<PostingSourceIdentity, PostingIdempotencyRecord>.from(records);
    final stagedPostings = Map<PostingSourceIdentity, ExactLedgerPosting>.from(postings);
    final tx = _MemoryTransaction(stagedRecords, stagedPostings, pending, (write) {
      if (failOn == write) throw StateError('Injected $write failure');
    });
    final result = await action(tx);
    records
      ..clear()
      ..addAll(stagedRecords);
    postings
      ..clear()
      ..addAll(stagedPostings);
    committedWrites.addAll(pending);
    return result;
  }
}

class _MemoryTransaction implements ExactAccountingPostingTransaction {
  _MemoryTransaction(this.records, this.postings, this.pending, this.beforeWrite);
  final Map<PostingSourceIdentity, PostingIdempotencyRecord> records;
  final Map<PostingSourceIdentity, ExactLedgerPosting> postings;
  final List<String> pending;
  final void Function(String) beforeWrite;

  @override
  Future<PostingIdempotencyRecord?> findExactIdempotencyRecord(PostingSourceIdentity source) async => records[source];
  @override
  Future<ExactLedgerPosting?> findExactPostingBySource(PostingSourceIdentity source) async => postings[source];
  @override
  Future<void> insertExactPosting(PostingSourceIdentity source, ExactLedgerPosting posting) async {
    beforeWrite('posting'); pending.add('posting'); postings[source] = posting;
  }
  @override
  Future<void> insertExactIdempotencyRecord(PostingIdempotencyRecord record) async {
    beforeWrite('idempotency'); pending.add('idempotency'); records[record.source] = record;
  }
  @override
  Future<void> appendExactAuditRecord(AccountingPostingAuditRecord record) async {
    beforeWrite('audit'); pending.add('audit');
  }
  @override
  Future<void> appendExactOutboxMessage(AccountingPostingOutboxMessage message) async {
    beforeWrite('outbox'); pending.add('outbox');
  }
  @override
  Future<LedgerPosting?> findPostingBySource(PostingSourceIdentity source) async => null;
  @override
  Future<void> insertPosting(LedgerPosting posting) async => throw UnimplementedError();
  @override
  Future<void> insertIdempotencyRecord(PostingIdempotencyRecord record) async => throw UnimplementedError();
  @override
  Future<void> appendAuditRecord(AccountingPostingAuditRecord record) async => throw UnimplementedError();
  @override
  Future<void> appendOutboxMessage(AccountingPostingOutboxMessage message) async => throw UnimplementedError();
}
