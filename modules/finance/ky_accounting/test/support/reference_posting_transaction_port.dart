import 'dart:convert';

import 'package:ky_accounting/accounting/accounting_core/models/journal_entry.dart';
import 'package:ky_accounting/accounting/accounting_core/services/posting_coordinator.dart';

/// Deterministic in-memory adapter used only to exercise the adapter contract.
/// It is not a production persistence implementation and provides no
/// cross-process, crash-recovery, or database transaction guarantees.
class ReferencePostingTransactionPort implements PostingTransactionPort {
  ReferencePostingTransactionPort({this.currentPeriodRevision = 'period-revision-4'});

  String? currentPeriodRevision;
  bool failNextCommit = false;
  int commitCount = 0;
  int _nextId = 1;
  final Map<String, PostingCommitReceipt> _receipts = {};

  int get committedCount => _receipts.length;

  @override
  Future<PostingCommitResult> commitAtomically(PostingCommand command) async {
    final scopeKey = jsonEncode([command.tenantId, command.legalEntityId, command.idempotencyKey]);
    final existing = _receipts[scopeKey];
    if (existing != null) {
      if (existing.payloadFingerprint == command.payloadFingerprint) {
        return PostingCommitted(existing);
      }
      return const PostingRejected(PostingRejection(code: PostingFailureCode.idempotencyConflict, message: 'Idempotency key was already used with a different payload.'));
    }

    if (command.periodRevision != null && currentPeriodRevision != null && command.periodRevision != currentPeriodRevision) {
      return const PostingRejected(PostingRejection(code: PostingFailureCode.periodConflict, message: 'Financial period revision is stale.'));
    }

    if (failNextCommit) {
      failNextCommit = false;
      return const PostingRejected(PostingRejection(code: PostingFailureCode.persistenceAborted, message: 'Simulated transaction abort before commit.'));
    }

    commitCount++;
    final id = _nextId++;
    final receipt = PostingCommitReceipt(
      postingId: 'posting-$id',
      journalId: command.draft.id,
      tenantId: command.tenantId,
      legalEntityId: command.legalEntityId,
      idempotencyKey: command.idempotencyKey,
      payloadFingerprint: command.payloadFingerprint,
      ledgerRevision: 'ledger-revision-$id',
      auditId: 'audit-$id',
      outboxEventIds: ['outbox-$id'],
      committedAt: DateTime.utc(2026, 12, 13),
      approvalRequestId: command.approvalRequestId,
    );
    _receipts[scopeKey] = receipt;
    return PostingCommitted(receipt);
  }
}