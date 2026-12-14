import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/services/posting_coordinator.dart';

void main() {
  group('DefaultPostingCoordinator', () {
    test('rejects missing tenant scope without calling the transaction port', () async {
      final port = _RecordingTransactionPort();
      final result = await DefaultPostingCoordinator(transactionPort: port).commit(_command(tenantId: ' '));
      expect(result, isA<PostingRejected>());
      expect((result as PostingRejected).rejection.code, PostingFailureCode.invalidCommand);
      expect(port.calls, 0);
    });
    test('delegates a valid command exactly once and returns its receipt', () async {
      final port = _RecordingTransactionPort();
      final command = _command();
      final result = await DefaultPostingCoordinator(transactionPort: port).commit(command);
      expect(port.calls, 1);
      expect(identical(port.lastCommand, command), isTrue);
      expect(result, isA<PostingCommitted>());
      expect((result as PostingCommitted).receipt.postingId, 'posting-1');
    });
    test('preserves typed adapter rejections', () async {
      final port = _RecordingTransactionPort(result: const PostingRejected(PostingRejection(code: PostingFailureCode.periodConflict, message: 'The financial period changed.')));
      final result = await DefaultPostingCoordinator(transactionPort: port).commit(_command());
      expect(result, isA<PostingRejected>());
      expect((result as PostingRejected).rejection.code, PostingFailureCode.periodConflict);
    });
  });
}

PostingCommand _command({String tenantId = 'tenant-1'}) => PostingCommand(
  commandId: 'command-1',
  idempotencyKey: 'tenant-1:entity-1:journal-1:v1:post',
  payloadFingerprint: 'sha256:canonical-payload',
  tenantId: tenantId,
  legalEntityId: 'entity-1',
  actorId: 'actor-1',
  source: const PostingSourceIdentity(type: 'manual-journal', id: 'journal-1', revision: '1', action: 'post'),
  draft: JournalDraft(id: 'journal-1', date: DateTime.utc(2026, 12, 13), reference: 'JRN-1', description: 'Test journal', source: JournalSource.manualAdjustment, lines: const []),
  approvalRequestId: 'approval-1',
  periodRevision: 'period-revision-4',
);

class _RecordingTransactionPort implements PostingTransactionPort {
  _RecordingTransactionPort({PostingCommitResult? result}) : result = result ?? PostingCommitted(PostingCommitReceipt(postingId: 'posting-1', journalId: 'journal-1', tenantId: 'tenant-1', legalEntityId: 'entity-1', idempotencyKey: 'tenant-1:entity-1:journal-1:v1:post', payloadFingerprint: 'sha256:canonical-payload', ledgerRevision: 'ledger-revision-1', auditId: 'audit-1', outboxEventIds: const ['event-1'], committedAt: DateTime.utc(2026, 12, 13), approvalRequestId: 'approval-1'));
  final PostingCommitResult result;
  int calls = 0;
  PostingCommand? lastCommand;
  @override
  Future<PostingCommitResult> commitAtomically(PostingCommand command) async { calls++; lastCommand = command; return result; }
}