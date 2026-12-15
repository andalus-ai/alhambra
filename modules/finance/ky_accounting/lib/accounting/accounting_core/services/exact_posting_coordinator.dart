import '../models/exact_ledger_posting.dart';
import '../ports/accounting_posting_transaction.dart';
import '../ports/exact_accounting_posting_transaction.dart';

/// The complete trusted source envelope for one exact-money posting request.
///
/// Tenant/company values must be derived from authenticated server context.
/// [posting] is immutable and must already carry a canonical business payload.
final class ExactPostingCommand {
  const ExactPostingCommand({
    required this.source,
    required this.posting,
    required this.actorId,
    required this.auditId,
    required this.outboxEventId,
    required this.outboxEventType,
    required this.outboxPayloadJson,
  });

  final PostingSourceIdentity source;
  final ExactLedgerPosting posting;
  final String actorId;
  final String auditId;
  final String outboxEventId;
  final String outboxEventType;
  final String outboxPayloadJson;

  String get contentFingerprint => posting.contentFingerprint;
}

enum ExactPostingFailureCode {
  invalidCommand,
  unauthorized,
  validationFailed,
  idempotencyConflict,
  corruptPersistenceState,
  persistenceAborted,
}

final class ExactPostingRejection {
  const ExactPostingRejection(this.code, this.message);
  final ExactPostingFailureCode code;
  final String message;
}

sealed class ExactPostingResult {
  const ExactPostingResult();
}

final class ExactPostingCommitted extends ExactPostingResult {
  const ExactPostingCommitted({
    required this.posting,
    required this.source,
    required this.contentFingerprint,
    required this.replayed,
  });

  final ExactLedgerPosting posting;
  final PostingSourceIdentity source;
  final String contentFingerprint;
  /// True when an earlier committed posting was returned without new writes.
  final bool replayed;
}

final class ExactPostingRejected extends ExactPostingResult {
  const ExactPostingRejected(this.rejection);
  final ExactPostingRejection rejection;
}

/// Authorization must use trusted actor, tenant and company context.
/// It runs before any persisted posting is read or returned.
abstract interface class ExactPostingAuthorization {
  Future<ExactPostingRejection?> authorize(ExactPostingCommand command);
}

/// Validates account eligibility, company ownership, currency and the
/// authoritative accounting period using the same transaction/snapshot that
/// will persist the posting. Implementations must fail closed if they cannot
/// prove those invariants transactionally.
abstract interface class ExactPostingContextValidator {
  Future<ExactPostingRejection?> validate(
    ExactAccountingPostingTransaction transaction,
    ExactPostingCommand command,
  );
}

/// Application orchestration for the exact-money persistence contract.
///
/// SQLite's BEGIN IMMEDIATE plus source-identity uniqueness serializes writers.
/// This coordinator still checks the full fingerprint and rejects corrupt or
/// conflicting replays. It never mixes legacy double-based posting APIs.
final class DefaultExactPostingCoordinator {
  const DefaultExactPostingCoordinator({
    required this.unitOfWork,
    required this.authorization,
    required this.contextValidator,
  });

  final ExactAccountingPostingUnitOfWork unitOfWork;
  final ExactPostingAuthorization authorization;
  final ExactPostingContextValidator contextValidator;

  Future<ExactPostingResult> commit(ExactPostingCommand command) async {
    final invalid = _validateEnvelope(command);
    if (invalid != null) return ExactPostingRejected(invalid);

    final authorizationFailure = await authorization.authorize(command);
    if (authorizationFailure != null) {
      return ExactPostingRejected(authorizationFailure);
    }

    try {
      return await unitOfWork.runExactInTransaction((transaction) async {
        final existingRecord =
            await transaction.findExactIdempotencyRecord(command.source);
        if (existingRecord != null) {
          if (existingRecord.contentFingerprint != command.contentFingerprint) {
            return const ExactPostingRejected(ExactPostingRejection(
              ExactPostingFailureCode.idempotencyConflict,
              'This source identity has already been posted with a different payload.',
            ));
          }
          final existingPosting =
              await transaction.findExactPostingBySource(command.source);
          if (existingPosting == null ||
              existingPosting.id != existingRecord.postingId) {
            return const ExactPostingRejected(ExactPostingRejection(
              ExactPostingFailureCode.corruptPersistenceState,
              'Idempotency evidence does not resolve to its immutable posting.',
            ));
          }
          return ExactPostingCommitted(
            posting: existingPosting,
            source: command.source,
            contentFingerprint: existingRecord.contentFingerprint,
            replayed: true,
          );
        }

        final validationFailure =
            await contextValidator.validate(transaction, command);
        if (validationFailure != null) {
          return ExactPostingRejected(validationFailure);
        }

        final posting = command.posting;
        final occurredAt = posting.postedAt.toUtc();
        await transaction.insertExactPosting(command.source, posting);
        await transaction.insertExactIdempotencyRecord(PostingIdempotencyRecord(
          source: command.source,
          contentFingerprint: command.contentFingerprint,
          postingId: posting.id,
          recordedAt: occurredAt,
        ));
        await transaction.appendExactAuditRecord(AccountingPostingAuditRecord(
          id: command.auditId,
          source: command.source,
          postingId: posting.id,
          actorId: command.actorId,
          action: 'accounting.exact_posting.created',
          occurredAt: occurredAt,
        ));
        await transaction.appendExactOutboxMessage(AccountingPostingOutboxMessage(
          eventId: command.outboxEventId,
          aggregateId: posting.id,
          eventType: command.outboxEventType,
          occurredAt: occurredAt,
          payloadJson: command.outboxPayloadJson,
        ));
        return ExactPostingCommitted(
          posting: posting,
          source: command.source,
          contentFingerprint: command.contentFingerprint,
          replayed: false,
        );
      });
    } on Object {
      return const ExactPostingRejected(ExactPostingRejection(
        ExactPostingFailureCode.persistenceAborted,
        'The exact posting transaction did not commit. Retry using the same source identity.',
      ));
    }
  }

  ExactPostingRejection? _validateEnvelope(ExactPostingCommand command) {
    final required = <String, String>{
      'tenantId': command.source.tenantId,
      'companyId': command.source.companyId,
      'sourceSystem': command.source.sourceSystem,
      'sourceType': command.source.sourceType,
      'sourceId': command.source.sourceId,
      'actorId': command.actorId,
      'auditId': command.auditId,
      'outboxEventId': command.outboxEventId,
      'outboxEventType': command.outboxEventType,
      'outboxPayloadJson': command.outboxPayloadJson,
    };
    final missing = required.entries
        .where((entry) => entry.value.trim().isEmpty)
        .map((entry) => entry.key)
        .toList(growable: false);
    if (missing.isNotEmpty) {
      return ExactPostingRejection(
        ExactPostingFailureCode.invalidCommand,
        'Required exact posting fields are missing: ${missing.join(', ')}.',
      );
    }
    if (command.posting.id.trim().isEmpty ||
        command.posting.journalId.trim().isEmpty ||
        !command.posting.isBalanced) {
      return const ExactPostingRejection(
        ExactPostingFailureCode.invalidCommand,
        'The exact ledger posting is incomplete or unbalanced.',
      );
    }
    return null;
  }
}
