import '../models/journal_entry.dart';

/// Stable source identity used to deduplicate a financial posting command.
class PostingSourceIdentity {
  const PostingSourceIdentity({required this.type, required this.id, required this.revision, required this.action});
  final String type;
  final String id;
  final String revision;
  final String action;
}

/// A fully scoped request to commit a journal proposal.
/// payloadFingerprint must come from a canonical, versioned encoding by trusted application code.
class PostingCommand {
  const PostingCommand({required this.commandId, required this.idempotencyKey, required this.payloadFingerprint, required this.tenantId, required this.legalEntityId, required this.actorId, required this.source, required this.draft, this.approvalRequestId, this.periodRevision, this.correlationId, this.causationId});
  final String commandId;
  final String idempotencyKey;
  final String payloadFingerprint;
  final String tenantId;
  final String legalEntityId;
  final String actorId;
  final PostingSourceIdentity source;
  final JournalDraft draft;
  final String? approvalRequestId;
  final String? periodRevision;
  final String? correlationId;
  final String? causationId;
}

/// Durable evidence returned only after the transaction adapter commits.
class PostingCommitReceipt {
  PostingCommitReceipt({required this.postingId, required this.journalId, required this.tenantId, required this.legalEntityId, required this.idempotencyKey, required this.payloadFingerprint, required this.ledgerRevision, required this.auditId, required Iterable<String> outboxEventIds, required this.committedAt, this.approvalRequestId}) : outboxEventIds = List.unmodifiable(outboxEventIds);
  final String postingId;
  final String journalId;
  final String tenantId;
  final String legalEntityId;
  final String idempotencyKey;
  final String payloadFingerprint;
  final String ledgerRevision;
  final String auditId;
  final List<String> outboxEventIds;
  final DateTime committedAt;
  final String? approvalRequestId;
}

enum PostingFailureCode { invalidCommand, validationFailed, approvalRejected, periodConflict, idempotencyConflict, scopeViolation, persistenceAborted, outboxFailure, unsupportedSchema, corruptRecord }

/// A typed, safe failure. Do not place raw infrastructure exceptions here.
class PostingRejection {
  const PostingRejection({required this.code, required this.message});
  final PostingFailureCode code;
  final String message;
}

sealed class PostingCommitResult { const PostingCommitResult(); }
final class PostingCommitted extends PostingCommitResult {
  const PostingCommitted(this.receipt);
  final PostingCommitReceipt receipt;
}
final class PostingRejected extends PostingCommitResult {
  const PostingRejected(this.rejection);
  final PostingRejection rejection;
}

/// The single persistence boundary for a financial posting.
/// Implementations atomically enforce scope, authorization, approval, source/idempotency
/// uniqueness, period concurrency, ledger writes, immutable audit and outbox enqueue.
/// Identical retries return the original receipt; changed payloads conflict.
abstract interface class PostingTransactionPort {
  Future<PostingCommitResult> commitAtomically(PostingCommand command);
}

abstract interface class PostingCoordinator {
  Future<PostingCommitResult> commit(PostingCommand command);
}

/// Fail-closed envelope validation before delegating once to the host adapter.
/// This class does not itself provide persistence, authorization, locking or idempotency.
class DefaultPostingCoordinator implements PostingCoordinator {
  const DefaultPostingCoordinator({required this.transactionPort});
  final PostingTransactionPort transactionPort;

  @override
  Future<PostingCommitResult> commit(PostingCommand command) {
    final requiredValues = <String, String>{
      'commandId': command.commandId,
      'idempotencyKey': command.idempotencyKey,
      'payloadFingerprint': command.payloadFingerprint,
      'tenantId': command.tenantId,
      'legalEntityId': command.legalEntityId,
      'actorId': command.actorId,
      'source.type': command.source.type,
      'source.id': command.source.id,
      'source.revision': command.source.revision,
      'source.action': command.source.action,
    };
    final missing = requiredValues.entries.where((entry) => entry.value.trim().isEmpty).map((entry) => entry.key).toList(growable: false);
    if (missing.isNotEmpty) {
      return Future.value(PostingRejected(PostingRejection(code: PostingFailureCode.invalidCommand, message: 'Required posting command fields are missing: ${missing.join(', ')}.')));
    }
    return transactionPort.commitAtomically(command);
  }
}