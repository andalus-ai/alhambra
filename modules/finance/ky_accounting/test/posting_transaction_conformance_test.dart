import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/services/posting_coordinator.dart';

import 'support/reference_posting_transaction_port.dart';

void main() {
  group('posting transaction adapter conformance fixture', () {
    test('concurrent identical retries return one original receipt', () async {
      final adapter = ReferencePostingTransactionPort();
      final coordinator = DefaultPostingCoordinator(transactionPort: adapter);
      final command = _command();
      final results = await Future.wait(List.generate(24, (_) => coordinator.commit(command)));
      final receipts = results.map((result) => (result as PostingCommitted).receipt).toSet();
      expect(receipts, hasLength(1));
      expect(adapter.commitCount, 1);
      expect(adapter.committedCount, 1);
    });

    test('same scoped idempotency key with changed payload is rejected', () async {
      final adapter = ReferencePostingTransactionPort();
      final coordinator = DefaultPostingCoordinator(transactionPort: adapter);
      expect(await coordinator.commit(_command()), isA<PostingCommitted>());
      final retry = await coordinator.commit(_command(payloadFingerprint: 'sha256:changed'));
      expect(retry, isA<PostingRejected>());
      expect((retry as PostingRejected).rejection.code, PostingFailureCode.idempotencyConflict);
      expect(adapter.committedCount, 1);
    });

    test('idempotency records are isolated by tenant and legal entity', () async {
      final adapter = ReferencePostingTransactionPort();
      final coordinator = DefaultPostingCoordinator(transactionPort: adapter);
      final first = await coordinator.commit(_command());
      final otherTenant = await coordinator.commit(_command(tenantId: 'tenant-2'));
      final otherEntity = await coordinator.commit(_command(legalEntityId: 'entity-2'));
      expect(first, isA<PostingCommitted>());
      expect(otherTenant, isA<PostingCommitted>());
      expect(otherEntity, isA<PostingCommitted>());
      expect(adapter.committedCount, 3);
      expect((otherTenant as PostingCommitted).receipt.tenantId, 'tenant-2');
      expect((otherEntity as PostingCommitted).receipt.legalEntityId, 'entity-2');
    });

    test('stale financial period revision rejects without recording a commit', () async {
      final adapter = ReferencePostingTransactionPort(currentPeriodRevision: 'period-revision-5');
      final result = await DefaultPostingCoordinator(transactionPort: adapter).commit(_command());
      expect(result, isA<PostingRejected>());
      expect((result as PostingRejected).rejection.code, PostingFailureCode.periodConflict);
      expect(adapter.committedCount, 0);
    });

    test('aborted transaction leaves no idempotency receipt and can be retried', () async {
      final adapter = ReferencePostingTransactionPort()..failNextCommit = true;
      final coordinator = DefaultPostingCoordinator(transactionPort: adapter);
      final failed = await coordinator.commit(_command());
      expect(failed, isA<PostingRejected>());
      expect((failed as PostingRejected).rejection.code, PostingFailureCode.persistenceAborted);
      expect(adapter.committedCount, 0);
      final retried = await coordinator.commit(_command());
      expect(retried, isA<PostingCommitted>());
      expect(adapter.committedCount, 1);
      expect(adapter.commitCount, 1);
    });
  });
}

PostingCommand _command({
  String tenantId = 'tenant-1',
  String legalEntityId = 'entity-1',
  String payloadFingerprint = 'sha256:canonical-payload',
}) => PostingCommand(
  commandId: 'command-1',
  idempotencyKey: 'journal-1:v1:post',
  payloadFingerprint: payloadFingerprint,
  tenantId: tenantId,
  legalEntityId: legalEntityId,
  actorId: 'actor-1',
  source: const PostingSourceIdentity(type: 'manual-journal', id: 'journal-1', revision: '1', action: 'post'),
  draft: JournalDraft(id: 'journal-1', date: DateTime.utc(2026, 12, 13), reference: 'JRN-1', description: 'Conformance journal', source: JournalSource.manualAdjustment, lines: const []),
  approvalRequestId: 'approval-1',
  periodRevision: 'period-revision-4',
);